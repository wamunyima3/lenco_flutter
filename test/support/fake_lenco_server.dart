import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:lenco_flutter/lenco_flutter.dart';

import 'recording_client.dart';
import 'test_keys.dart';

/// A local server that behaves like Lenco's sandbox, over real HTTP.
///
/// It follows the published docs: test phone numbers decide the outcome, a
/// reference can be used once, and cards must be encrypted.
class FakeLencoServer {
  FakeLencoServer._(this._server) {
    _server.listen((request) => unawaited(_handle(request)));
  }

  static Future<FakeLencoServer> start() async =>
      FakeLencoServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  static const apiKey = 'sandbox-key';

  final HttpServer _server;
  final _keys = TestKeys();

  /// Payments and transfers that Lenco accepted, by reference.
  final Map<String, Map<String, Object?>> collections = {};
  final Map<String, Map<String, Object?>> transfers = {};
  final Map<String, String> _outcomes = {};

  /// Process the next POST, then drop the connection without answering.
  bool dropNextAnswer = false;

  /// Answer this many requests with an HTML 502 page before recovering.
  int gatewayErrors = 0;

  String get url => 'http://127.0.0.1:${_server.port}/access/v2';

  LencoClient client({String key = apiKey}) => LencoClient(
    config: LencoConfig(
      apiKey: key,
      baseUrl: url,
      retryBackoffBase: const Duration(milliseconds: 5),
    ),
  );

  Future<void> stop() => _server.close(force: true);

  /// What the bank does after the customer approves on its page.
  void approveCard(Uri page) => _finish(page.pathSegments.last, 'successful');

  Future<void> _handle(HttpRequest request) async {
    final text = await utf8.decodeStream(request);
    final response = request.response;
    if (gatewayErrors > 0) {
      gatewayErrors--;
      response
        ..statusCode = 502
        ..headers.contentType = ContentType.html
        ..write('<html>Bad gateway</html>');
      return response.close();
    }
    final body = text.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(text) as Map<String, dynamic>;
    final (
      status,
      json,
    ) = request.headers.value('authorization') == 'Bearer $apiKey'
        ? _route(
            request.method,
            request.uri.pathSegments.skip(2).toList(),
            body,
          )
        : _error(401, 'Unauthorized', '09');

    if (request.method == 'POST' && dropNextAnswer) {
      dropNextAnswer = false;
      (await response.detachSocket(writeHeaders: false)).destroy();
      return;
    }
    response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(json));
    await response.close();
  }

  (int, Object?) _route(
    String method,
    List<String> path,
    Map<String, dynamic> body,
  ) => switch ((method, path)) {
    ('GET', ['encryption-key']) => (200, ok(_keys.publicJson)),
    ('GET', ['collections', 'status', final reference]) => _status(reference),
    ('POST', ['collections', 'mobile-money']) => _mobileMoney(body),
    ('POST', ['collections', 'mobile-money', 'submit-otp']) => _otp(body),
    ('POST', ['collections', 'card']) => _card(body),
    ('POST', ['transfers', _]) => _transfer(body),
    ('GET', ['transfers', 'status', final reference]) =>
      transfers[reference] == null
          ? _error(404, 'Transfer not found', '11')
          : (200, ok(transfers[reference])),
    _ => (404, {'success': false, 'message': 'Not Found'}),
  };

  (int, Object?) _mobileMoney(Map<String, dynamic> body) {
    final reference = body['reference'] as String;
    if (collections.containsKey(reference)) return _duplicate;
    final phone = body['phone'] as String;
    final status = phone == '0971234567' ? 'otp-required' : 'pay-offline';
    _outcomes[reference] = switch (phone) {
      '0962222222' => 'Not enough funds',
      '0972222222' => 'Incorrect Pin',
      _ => 'successful',
    };
    collections[reference] = {
      ...collectionJson(status: status, reference: reference),
      'id': 'id-$reference',
      'amount': '${body['amount']}',
      'mobileMoneyDetails': {
        'country': body['country'],
        'phone': phone,
        'operator': body['operator'],
        'accountName': null,
        'operatorTransactionId': null,
      },
    };
    return (200, ok(collections[reference]));
  }

  (int, Object?) _otp(Map<String, dynamic> body) {
    final reference = (body['id'] as String).substring('id-'.length);
    if (body['otp'] != '000000') return _error(400, 'Invalid OTP', '01');
    collections[reference]!['status'] = 'pay-offline';
    return (200, ok(collections[reference]));
  }

  (int, Object?) _card(Map<String, dynamic> body) {
    final payload = _keys.decrypt(body['encryptedPayload'] as String).payload;
    final reference = payload['reference'] as String;
    if (collections.containsKey(reference)) return _duplicate;
    final number = (payload['card'] as Map)['number'] as String;
    collections[reference] = {
      ...collectionJson(status: '3ds-auth-required', reference: reference),
      'amount': payload['amount'],
      'type': 'card',
      'cardDetails': {
        'firstName': null,
        'lastName': null,
        'bin': number.substring(0, 6),
        'last4': number.substring(number.length - 4),
        'cardType': 'visa',
      },
    };
    return (
      200,
      {
        ...ok(collections[reference]),
        'meta': {
          'authorization': {
            'mode': 'redirect',
            'redirect': 'https://bank.example/approve/$reference',
          },
        },
      },
    );
  }

  /// Mobile money payments finish on the second check.
  (int, Object?) _status(String reference) {
    final collection = collections[reference];
    // The live API answers an unknown reference this way.
    if (collection == null) {
      return _error(400, 'Collection details was not found', '10');
    }
    final answer = ok({...collection});
    if (collection['status'] == 'pay-offline') {
      _finish(reference, _outcomes[reference]!);
    }
    return (200, answer);
  }

  void _finish(String reference, String outcome) {
    final isPaid = outcome == 'successful';
    collections[reference]!.addAll({
      'status': isPaid ? 'successful' : 'failed',
      'reasonForFailure': isPaid ? null : outcome,
      'completedAt': '2024-03-13T17:07:44.778Z',
    });
  }

  (int, Object?) _transfer(Map<String, dynamic> body) {
    final reference = body['reference'] as String;
    if (transfers.containsKey(reference)) return _duplicate;
    transfers[reference] = {
      'id': 'id-$reference',
      'amount': '${body['amount']}',
      'fee': '8.50',
      'currency': 'ZMW',
      'narration': body['narration'] ?? '',
      'initiatedAt': '2024-03-13T17:06:44.778Z',
      'completedAt': '2024-03-13T17:06:50.778Z',
      'accountId': body['accountId'],
      'creditAccount': null,
      'status': 'successful',
      'reasonForFailure': null,
      'reference': reference,
      'lencoReference': '240730009',
      'extraData': {'nipSessionId': null},
      'source': 'api',
    };
    return (200, ok(transfers[reference]));
  }

  static final _duplicate = _error(400, 'Duplicate reference', '04');

  static (int, Object?) _error(int status, String message, String code) => (
    status,
    {'status': false, 'message': message, 'data': null, 'errorCode': code},
  );
}
