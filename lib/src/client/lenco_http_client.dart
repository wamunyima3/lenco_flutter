import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:lenco_flutter/src/client/lenco_config.dart';
import 'package:lenco_flutter/src/exceptions/lenco_exception.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';
import 'package:lenco_flutter/src/utils/log_redactor.dart';

/// A successful response from Lenco.
class LencoResponse {
  /// Wraps a decoded response [body].
  const LencoResponse(
    this.body, {
    this.method,
    this.endpoint,
    this.isRepeatable = true,
  });

  /// The whole decoded body, exactly as Lenco sent it.
  final Map<String, dynamic> body;

  /// HTTP method of the request.
  final String? method;

  /// Path of the request, relative to the base URL.
  final String? endpoint;

  /// Whether the request has no side effects.
  final bool isRepeatable;

  /// The `data` field.
  Object? get data => body['data'];

  /// The `meta` field, used for pagination and card authorization.
  Map<String, dynamic>? get meta => switch (body['meta']) {
    final Map<String, dynamic> meta => meta,
    _ => null,
  };

  /// Reads [data] as one object.
  T object<T>(T Function(Map<String, dynamic> json) fromJson) => _read(
    () => switch (data) {
      final Map<String, dynamic> json => fromJson(json),
      _ => throw const LencoParseException('Expected "data" to be an object.'),
    },
  );

  /// Reads [data] as a page of objects.
  LencoPage<T> page<T>(T Function(Map<String, dynamic> json) fromJson) => _read(
    () => switch (data) {
      final List<dynamic> items => LencoPage(
        items.whereType<Map<String, dynamic>>().map(fromJson),
        meta: meta,
      ),
      _ => throw const LencoParseException('Expected "data" to be a list.'),
    },
  );

  T _read<T>(T Function() read) {
    try {
      return read();
    } on LencoParseException catch (error) {
      throw LencoParseException(
        error.message,
        response: body,
        method: method,
        endpoint: endpoint,
        cause: error,
        isOutcomeUnknown: !isRepeatable,
      );
    }
  }
}

/// Sends requests to Lenco and turns failures into typed exceptions.
///
/// Use it through `LencoClient.rest` to call an endpoint the SDK does not
/// cover yet.
class LencoHttpClient {
  /// Creates a client. A [client] passed in is never closed by the SDK.
  LencoHttpClient(this.config, {http.Client? client}) : _injected = client;

  /// The configuration in use.
  final LencoConfig config;

  final http.Client? _injected;
  http.Client? _owned;
  final _random = Random();

  http.Client get _client => _injected ?? (_owned ??= http.Client());

  /// Sends a GET request. Null [query] values are left out.
  Future<LencoResponse> get(String path, {Map<String, Object?>? query}) =>
      _send('GET', path, query: query, isRepeatable: true);

  /// Sends a POST request. Null [body] values are left out.
  ///
  /// Set [isRepeatable] only for requests with no side effects. Others are not
  /// retried after a timeout or server error, because the first attempt may
  /// have gone through.
  Future<LencoResponse> post(
    String path, {
    Map<String, Object?> body = const {},
    bool isRepeatable = false,
  }) => _send('POST', path, body: body, isRepeatable: isRepeatable);

  /// Releases open connections. The next request opens a new one.
  void close() {
    _owned?.close();
    _owned = null;
  }

  Future<LencoResponse> _send(
    String method,
    String path, {
    required bool isRepeatable,
    Map<String, Object?>? query,
    Map<String, Object?>? body,
  }) async {
    final uri = _uri(path, query);
    final payload = body == null
        ? null
        : {for (final MapEntry(:key, :value) in body.entries) key: ?value};

    for (var attempt = 0; ; attempt++) {
      final client = _client;
      try {
        return await _attempt(client, method, path, uri, payload, isRepeatable);
      } on LencoException catch (error) {
        final canRetry = switch (error) {
          // A rate-limited request was not processed, so repeating it is safe.
          LencoRateLimitException() => true,
          LencoNetworkException() || LencoServerException() => isRepeatable,
          _ => false,
        };
        final wasClosed = _injected == null && !identical(client, _owned);
        if (!canRetry || wasClosed || attempt >= config.maxRetries) rethrow;
        await Future<void>.delayed(_delay(attempt, error));
      }
    }
  }

  Future<LencoResponse> _attempt(
    http.Client client,
    String method,
    String path,
    Uri uri,
    Map<String, Object?>? payload,
    bool isRepeatable,
  ) async {
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Accept': 'application/json',
        ...await config.headers(),
      });
    if (payload != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(payload);
    }
    _log('$method $path', payload);

    final http.Response response;
    try {
      response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(config.timeout);
    } on TimeoutException catch (error) {
      throw LencoNetworkException(
        'Lenco did not respond within ${config.timeout.inSeconds} seconds.',
        method: method,
        endpoint: path,
        cause: error,
        isTimeout: true,
        isOutcomeUnknown: !isRepeatable,
      );
    } on Exception catch (error) {
      // Covers ClientException and, on native platforms, TLS failures.
      throw LencoNetworkException(
        'Could not reach Lenco. Check the internet connection.',
        method: method,
        endpoint: path,
        cause: error,
        isOutcomeUnknown: !isRepeatable,
      );
    }
    return _read(response, method, path, isRepeatable);
  }

  LencoResponse _read(
    http.Response response,
    String method,
    String path,
    bool isRepeatable,
  ) {
    final status = response.statusCode;
    final json = _decode(response);
    _log('$status $method $path', json);

    final isSuccess = status >= 200 && status < 300;
    if (isSuccess && json?['status'] == true) {
      return LencoResponse(
        json!,
        method: method,
        endpoint: path,
        isRepeatable: isRepeatable,
      );
    }

    final requestId =
        response.headers['x-request-id'] ?? response.headers['cf-ray'];
    if (isSuccess && json?['status'] != false) {
      throw LencoParseException(
        'Lenco sent a response that is not in the documented format.',
        statusCode: status,
        response: json,
        method: method,
        endpoint: path,
        requestId: requestId,
        isOutcomeUnknown: !isRepeatable,
      );
    }

    final message = switch (json?['message']) {
      final String text when text.isNotEmpty => text,
      _ => 'Lenco returned HTTP $status.',
    };
    final errorCode = json?['errorCode']?.toString();
    throw switch (status) {
      400 when method == 'GET' && _isNotFound(errorCode, message) =>
        LencoNotFoundException(
          message,
          statusCode: status,
          errorCode: errorCode,
          response: json,
          method: method,
          endpoint: path,
          requestId: requestId,
        ),
      400 || 422 => LencoValidationException(
        message,
        statusCode: status,
        errorCode: errorCode,
        response: json,
        method: method,
        endpoint: path,
        requestId: requestId,
      ),
      401 || 403 => LencoAuthenticationException(
        message,
        statusCode: status,
        errorCode: errorCode,
        response: json,
        method: method,
        endpoint: path,
        requestId: requestId,
      ),
      404 => LencoNotFoundException(
        message,
        statusCode: status,
        errorCode: errorCode,
        response: json,
        method: method,
        endpoint: path,
        requestId: requestId,
      ),
      429 => LencoRateLimitException(
        message,
        statusCode: status,
        errorCode: errorCode,
        response: json,
        method: method,
        endpoint: path,
        requestId: requestId,
        retryAfter: _retryAfter(response),
      ),
      >= 500 => LencoServerException(
        message,
        statusCode: status,
        errorCode: errorCode,
        response: json,
        method: method,
        endpoint: path,
        requestId: requestId,
        isOutcomeUnknown: !isRepeatable,
      ),
      _ => LencoException(
        message,
        statusCode: status,
        errorCode: errorCode,
        response: json,
        method: method,
        endpoint: path,
        requestId: requestId,
      ),
    };
  }

  static Map<String, dynamic>? _decode(http.Response response) {
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      return json is Map<String, dynamic> ? json : null;
    } on FormatException {
      return null;
    }
  }

  static Duration? _retryAfter(http.Response response) {
    final seconds = int.tryParse(response.headers['retry-after'] ?? '');
    return seconds == null || seconds < 0 ? null : Duration(seconds: seconds);
  }

  Duration _delay(int attempt, LencoException error) {
    if (error is LencoRateLimitException && error.retryAfter != null) {
      final wait = error.retryAfter!;
      return wait < config.timeout ? wait : config.timeout;
    }
    // Jitter stops many devices from retrying at the same moment.
    final jitter = 0.5 + _random.nextDouble() / 2;
    return config.retryBackoffBase * (1 << attempt) * jitter;
  }

  Uri _uri(String path, Map<String, Object?>? query) {
    final uri = Uri.parse('${config.baseUrl}/$path');
    final parameters = {
      for (final MapEntry(:key, :value) in (query ?? const {}).entries)
        if (value != null) key: '$value',
    };
    return parameters.isEmpty ? uri : uri.replace(queryParameters: parameters);
  }

  void _log(String summary, Object? json) {
    final logger = config.logger;
    if (logger == null) return;
    final body = json == null ? '' : ' ${jsonEncode(LogRedactor.redact(json))}';
    logger('[Lenco] $summary$body');
  }

  /// Lenco answers 400 with a general error, not 404, for an unknown payment.
  static bool _isNotFound(String? errorCode, String message) =>
      errorCode == LencoErrorCode.notFound.value ||
      (errorCode == LencoErrorCode.general.value &&
          message.toLowerCase().contains('not found'));
}
