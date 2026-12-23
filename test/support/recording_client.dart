import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lenco_flutter/lenco_flutter.dart';

/// Answers requests from a script and remembers them.
class RecordingClient {
  RecordingClient(this._respond);

  /// Answers every request with [body].
  RecordingClient.json(Object? body, {int status = 200})
    : this((_) => jsonResponse(body, status: status));

  final http.Response Function(http.Request request) _respond;
  final List<http.Request> requests = [];

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    return _respond(request);
  });

  /// An SDK client that uses this script and retries without delay.
  LencoClient lenco({
    int maxRetries = 2,
    Duration timeout = const Duration(seconds: 5),
    void Function(String)? logger,
  }) => LencoClient(
    config: LencoConfig(
      apiKey: 'test-key',
      baseUrl: LencoConfig.sandboxUrl,
      maxRetries: maxRetries,
      retryBackoffBase: Duration.zero,
      timeout: timeout,
      logger: logger,
    ),
    httpClient: client,
  );

  Map<String, dynamic> get lastBody =>
      jsonDecode(requests.last.body) as Map<String, dynamic>;
}

http.Response jsonResponse(
  Object? body, {
  int status = 200,
  Map<String, String> headers = const {},
}) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8', ...headers},
);

/// A successful envelope around [data].
Map<String, Object?> ok(Object? data) => {
  'status': true,
  'message': '',
  'data': data,
};

/// A collection as Lenco returns it.
Map<String, Object?> collectionJson({
  String status = 'pay-offline',
  String reference = 'ref-1',
  String? reasonForFailure,
}) => {
  'id': 'collection-1',
  'initiatedAt': '2024-03-13T17:06:44.778Z',
  'completedAt': null,
  'amount': '13.00',
  'fee': null,
  'bearer': 'merchant',
  'currency': 'ZMW',
  'reference': reference,
  'lencoReference': '240730008',
  'type': 'mobile-money',
  'status': status,
  'source': 'api',
  'reasonForFailure': reasonForFailure,
  'settlementStatus': null,
  'settlement': null,
  'mobileMoneyDetails': null,
  'bankAccountDetails': null,
  'cardDetails': null,
};
