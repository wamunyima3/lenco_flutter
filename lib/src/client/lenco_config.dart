import 'dart:async';

import 'package:meta/meta.dart';

/// Supplies request headers, for example a fresh session token per request.
typedef LencoHeadersProvider = FutureOr<Map<String, String>> Function();

/// Where and how the SDK sends requests.
@immutable
class LencoConfig {
  /// Talks to Lenco directly.
  ///
  /// [baseUrl] may be a host (`https://api.lenco.co`) or include the API path
  /// (`https://api.lenco.co/access/v2`).
  LencoConfig({
    required String apiKey,
    String baseUrl = productionUrl,
    this.timeout = const Duration(seconds: 30),
    this.maxRetries = 2,
    this.retryBackoffBase = const Duration(milliseconds: 400),
    this.logger,
  }) : assert(maxRetries >= 0, 'maxRetries must not be negative'),
       baseUrl = _withApiPath(baseUrl),
       headers = _bearer(apiKey);

  /// Talks to your own backend, which forwards to Lenco.
  ///
  /// Recommended for released apps: anything shipped in an app can be
  /// extracted, including your secret API key. [baseUrl] is used exactly as
  /// given, and [headers] should authenticate the user with your backend.
  LencoConfig.proxy({
    required String baseUrl,
    LencoHeadersProvider? headers,
    this.timeout = const Duration(seconds: 30),
    this.maxRetries = 2,
    this.retryBackoffBase = const Duration(milliseconds: 400),
    this.logger,
  }) : assert(maxRetries >= 0, 'maxRetries must not be negative'),
       baseUrl = _trim(baseUrl),
       headers = headers ?? _noHeaders;

  /// Host of the live environment. Requests move real money.
  static const productionUrl = 'https://api.lenco.co';

  /// Host of the sandbox environment.
  static const sandboxUrl = 'https://sandbox.lenco.co';

  /// URL that endpoint paths are appended to.
  final String baseUrl;

  /// Supplies the authentication headers for each request.
  final LencoHeadersProvider headers;

  /// How long to wait for a response.
  final Duration timeout;

  /// How many times to retry a request that is safe to repeat.
  final int maxRetries;

  /// Delay before the first retry. It doubles for each retry after that.
  final Duration retryBackoffBase;

  /// Receives request and response logs with sensitive values redacted.
  ///
  /// Logging is off when this is null.
  final void Function(String message)? logger;

  static Map<String, String> _noHeaders() => const {};

  static LencoHeadersProvider _bearer(String apiKey) {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw ArgumentError.value('', 'apiKey', 'Must not be empty');
    }
    return () => {'Authorization': 'Bearer $key'};
  }

  static String _trim(String url) => url.trim().replaceAll(RegExp(r'/+$'), '');

  static String _withApiPath(String url) {
    final trimmed = _trim(url);
    return Uri.parse(trimmed).path.isEmpty ? '$trimmed/access/v2' : trimmed;
  }

  /// Never includes the API key.
  @override
  String toString() => 'LencoConfig($baseUrl)';
}
