import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lenco_flutter/lenco_flutter.dart';

import 'support/recording_client.dart';

Future<LencoCollection> _collect(LencoClient lenco) =>
    lenco.collections.createMobileMoneyCollection(
      amount: 50,
      reference: 'ref-1',
      phone: '0961111111',
      operator: MobileMoneyOperator.mtn,
    );

Future<LencoException> _failure(Future<Object?> request) async {
  try {
    await request;
  } on LencoException catch (error) {
    return error;
  }
  fail('Expected a LencoException');
}

void main() {
  group('configuration', () {
    test('uses the hosts Lenco documents', () {
      expect(
        LencoClient.sandbox(apiKey: 'k').rest.config.baseUrl,
        'https://sandbox.lenco.co/access/v2',
      );
      expect(
        LencoClient.production(apiKey: 'k').rest.config.baseUrl,
        'https://api.lenco.co/access/v2',
      );
    });

    test('accepts a base URL with or without the API path', () {
      for (final url in [
        'https://api.lenco.co',
        'https://api.lenco.co/',
        'https://api.lenco.co/access/v2',
        'https://api.lenco.co/access/v2/',
      ]) {
        expect(
          LencoConfig(apiKey: 'k', baseUrl: url).baseUrl,
          'https://api.lenco.co/access/v2',
        );
      }
    });

    test('rejects an empty key and never prints it', () {
      expect(() => LencoConfig(apiKey: ' '), throwsArgumentError);
      expect('${LencoConfig(apiKey: 'secret')}', isNot(contains('secret')));
    });

    test('a proxy gets its own headers and exact URL', () async {
      final server = RecordingClient.json(ok(<Object>[]));
      var token = 0;
      final lenco = LencoClient(
        config: LencoConfig.proxy(
          baseUrl: 'https://shop.example/pay/',
          headers: () async => {'Authorization': 'Session ${++token}'},
        ),
        httpClient: server.client,
      );
      await lenco.banks.getBanks();
      await lenco.banks.getBanks();
      expect('${server.requests.last.url}', 'https://shop.example/pay/banks');
      expect(server.requests.last.headers['Authorization'], 'Session 2');
    });
  });

  group('errors', () {
    final cases = <int, TypeMatcher<LencoException>>{
      400: isA<LencoValidationException>(),
      401: isA<LencoAuthenticationException>(),
      403: isA<LencoAuthenticationException>(),
      404: isA<LencoNotFoundException>(),
      429: isA<LencoRateLimitException>(),
      500: isA<LencoServerException>(),
      503: isA<LencoServerException>(),
      418: isA<LencoException>(),
    };
    for (final MapEntry(key: status, value: matcher) in cases.entries) {
      test('HTTP $status keeps the reason and code', () async {
        final server = RecordingClient.json({
          'status': false,
          'message': 'Reason',
          'errorCode': '04',
        }, status: status);
        final error = await _failure(server.lenco().banks.getBanks());
        expect(error, matcher);
        expect(error.message, 'Reason');
        expect(error.statusCode, status);
        expect(error.code, LencoErrorCode.invalidOrDuplicateReference);
        expect(error.endpoint, 'banks');
      });
    }

    test('an unknown payment is not found, though Lenco sends 400', () async {
      final server = RecordingClient.json({
        'status': false,
        'message': 'Collection details was not found',
        'errorCode': '10',
      }, status: 400);
      final error = await _failure(
        server.lenco().collections.getCollectionStatus('ref-1'),
      );
      expect(error, isA<LencoNotFoundException>());
      expect(error.statusCode, 400);
      // A rejected payment is still a rejected payment.
      expect(
        await _failure(_collect(server.lenco())),
        isA<LencoValidationException>(),
      );
    });

    test('a refused IP address says how to fix it', () async {
      Future<LencoException> failure(String message) => _failure(
        RecordingClient.json({
          'status': false,
          'message': message,
          'errorCode': '09',
        }, status: 401).lenco().banks.getBanks(),
      );
      for (final message in [
        'IP Address is not whitelisted',
        'No IP Address has been whitelisted',
      ]) {
        final error = await failure(message) as LencoAuthenticationException;
        expect(error.isIpAddressRefused, isTrue);
        expect(error.message, message);
        expect('$error', contains('doc/server.md'));
      }
      expect('${await failure('Unauthorized')}', isNot(contains('server.md')));
    });

    test('an HTML error page keeps its HTTP status', () async {
      final server = RecordingClient(
        (_) => http.Response('<html>Bad gateway</html>', 502),
      );
      final error = await _failure(server.lenco().banks.getBanks());
      expect(error, isA<LencoServerException>());
      expect(server.requests, hasLength(3));
    });

    test('status false with HTTP 200 is an error', () async {
      final server = RecordingClient.json({'status': false, 'message': 'No'});
      expect((await _failure(server.lenco().banks.getBanks())).message, 'No');
    });

    test('an unreadable result keeps the response and says so', () async {
      final server = RecordingClient.json(ok({'unexpected': true}));
      final error = await _failure(_collect(server.lenco()));
      expect(error, isA<LencoParseException>());
      expect(error.isOutcomeUnknown, isTrue);
      expect(error.response?['data'], {'unexpected': true});
    });

    test('unknown error codes and fields do not break anything', () async {
      expect(LencoErrorCode.parse('99'), LencoErrorCode.unknown);
      final server = RecordingClient.json(
        ok({...collectionJson(status: 'brand-new'), 'added': 1}),
      );
      final collection = await _collect(server.lenco());
      expect(collection.status, LencoCollectionStatus.unknown);
      expect(collection.status.isFinal, isFalse);
      expect(collection.raw['status'], 'brand-new');
      expect(collection.raw['added'], 1);
    });
  });

  group('retries', () {
    RecordingClient failsThenWorks(int failures, int status, Object data) {
      var count = 0;
      return RecordingClient(
        (_) => count++ < failures
            ? jsonResponse({'status': false, 'message': 'x'}, status: status)
            : jsonResponse(ok(data)),
      );
    }

    test('reads are retried after a server error', () async {
      final server = failsThenWorks(2, 503, <Object>[]);
      expect(await server.lenco().banks.getBanks(), isEmpty);
      expect(server.requests, hasLength(3));
    });

    test('lookups are retried although they are POSTs', () async {
      final server = failsThenWorks(1, 500, {'accountName': 'Mary'});
      final details = await server.lenco().resolve.lencoMerchant(
        tillNumber: '1',
      );
      expect(details.accountName, 'Mary');
    });

    test('a payment is never repeated after a server error', () async {
      final server = failsThenWorks(1, 500, collectionJson());
      final error = await _failure(_collect(server.lenco()));
      expect(server.requests, hasLength(1));
      expect(error.isOutcomeUnknown, isTrue);
    });

    test('a payment is never repeated after a timeout', () async {
      var count = 0;
      final lenco = LencoClient(
        config: LencoConfig(
          apiKey: 'k',
          timeout: const Duration(milliseconds: 20),
          retryBackoffBase: Duration.zero,
        ),
        httpClient: _HangingClient(() => count++),
      );
      final error = await _failure(_collect(lenco));
      expect(count, 1);
      expect((error as LencoNetworkException).isTimeout, isTrue);
      expect(error.isOutcomeUnknown, isTrue);
    });

    test(
      'a rate-limited payment is repeated, as it was not processed',
      () async {
        final server = failsThenWorks(1, 429, collectionJson());
        expect(
          (await _collect(server.lenco())).status,
          LencoCollectionStatus.payOffline,
        );
      },
    );

    test('TLS failures are reported as network errors', () async {
      final server = RecordingClient(
        (_) => throw const HandshakeException('bad certificate'),
      );
      final error = await _failure(_collect(server.lenco()));
      expect(error, isA<LencoNetworkException>());
      expect(error.cause, isA<HandshakeException>());
      expect(server.requests, hasLength(1));
    });

    test('Retry-After is reported', () async {
      final server = RecordingClient(
        (_) => jsonResponse(
          {'status': false},
          status: 429,
          headers: {'retry-after': '7'},
        ),
      );
      final error = await _failure(
        server.lenco(maxRetries: 0).banks.getBanks(),
      );
      expect(
        (error as LencoRateLimitException).retryAfter,
        const Duration(seconds: 7),
      );
    });
  });

  test('the client works again after close (issue #1)', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(ok(<Object>[])));
      await request.response.close();
    });
    final lenco = LencoClient.proxy(baseUrl: 'http://127.0.0.1:${server.port}');
    expect(await lenco.banks.getBanks(), isEmpty);
    lenco.close();
    expect(await lenco.banks.getBanks(), isEmpty);
    lenco.close();
  });

  test('an injected HTTP client is not closed', () async {
    final server = RecordingClient.json(ok(<Object>[]));
    final lenco = server.lenco()..close();
    expect(await lenco.banks.getBanks(), isEmpty);
  });

  test('logs hide keys and personal details', () async {
    final logs = <String>[];
    final server = RecordingClient.json(ok(collectionJson()));
    await _collect(server.lenco(logger: logs.add));
    final output = logs.join('\n');
    expect(output, contains('POST collections/mobile-money'));
    expect(output, contains('"phone":"***"'));
    expect(output, isNot(contains('0961111111')));
    expect(output, isNot(contains('test-key')));
  });
}

class _HangingClient extends http.BaseClient {
  _HangingClient(this.onSend);

  final void Function() onSend;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    onSend();
    return Completer<http.StreamedResponse>().future;
  }
}
