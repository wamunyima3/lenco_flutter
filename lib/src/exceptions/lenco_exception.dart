/// Lenco's documented `errorCode` values.
enum LencoErrorCode {
  /// One or more parameters are invalid.
  validation('01'),

  /// The account does not have enough money.
  insufficientFunds('02'),

  /// The account's transfer limit has been exceeded.
  transferLimitExceeded('03'),

  /// The reference is invalid or has been used before.
  invalidOrDuplicateReference('04'),

  /// The recipient account is invalid.
  invalidRecipient('05'),

  /// The debit account is restricted.
  debitAccountRestricted('06'),

  /// The bulk transfer reference is invalid or has been used before.
  invalidOrDuplicateBulkReference('07'),

  /// The bulk transfer has an invalid number of transfers.
  invalidBulkTransferCount('08'),

  /// The API key is invalid, or its IP address is not allowed.
  unauthorized('09'),

  /// A general error.
  general('10'),

  /// The resource does not exist.
  notFound('11'),

  /// The mobile number is invalid.
  invalidMobileNumber('12'),

  /// The API key may not access this resource.
  accessDenied('13'),

  /// Missing, or a code this SDK version does not know.
  unknown('');

  const LencoErrorCode(this.value);

  /// The code Lenco sends.
  final String value;

  /// The matching code, or [unknown].
  static LencoErrorCode parse(String? value) =>
      values.firstWhere((code) => code.value == value, orElse: () => unknown);
}

/// Base class of every error the SDK throws for a request.
class LencoException implements Exception {
  /// Creates an exception.
  const LencoException(
    this.message, {
    this.statusCode,
    this.errorCode,
    this.response,
    this.method,
    this.endpoint,
    this.requestId,
    this.cause,
    this.isOutcomeUnknown = false,
  });

  /// Human-readable reason, from Lenco where available.
  final String message;

  /// HTTP status code, if a response arrived.
  final int? statusCode;

  /// Lenco's raw `errorCode`. See [code] for the typed value.
  final String? errorCode;

  /// The decoded response body, if there was one.
  final Map<String, dynamic>? response;

  /// HTTP method of the failed request.
  final String? method;

  /// Path of the failed request, relative to the base URL.
  final String? endpoint;

  /// Identifier to quote when contacting Lenco support.
  final String? requestId;

  /// The underlying error, if any.
  final Object? cause;

  /// Whether Lenco may have processed the request despite this error.
  ///
  /// When true for a collection or transfer, look it up by reference before
  /// trying again. Trying again with a new reference could charge twice.
  final bool isOutcomeUnknown;

  /// Typed form of [errorCode].
  LencoErrorCode get code => LencoErrorCode.parse(errorCode);

  String get _name => 'LencoException';

  @override
  String toString() {
    final details = [
      if (method != null) '$method $endpoint',
      if (statusCode != null) 'status $statusCode',
      if (errorCode != null) 'code $errorCode',
      if (requestId != null) 'request $requestId',
      if (isOutcomeUnknown) 'outcome unknown',
    ];
    final suffix = details.isEmpty ? '' : ' (${details.join(', ')})';
    return '$_name: $message$suffix';
  }
}

/// Lenco rejected the request's parameters (400 or 422).
class LencoValidationException extends LencoException {
  /// Creates a validation exception.
  const LencoValidationException(
    super.message, {
    super.statusCode,
    super.errorCode,
    super.response,
    super.method,
    super.endpoint,
    super.requestId,
  });

  @override
  String get _name => 'LencoValidationException';
}

/// The API key was rejected or lacks access (401 or 403).
///
/// Lenco also returns this when the caller's IP address is not whitelisted.
class LencoAuthenticationException extends LencoException {
  /// Creates an authentication exception.
  const LencoAuthenticationException(
    super.message, {
    super.statusCode,
    super.errorCode,
    super.response,
    super.method,
    super.endpoint,
    super.requestId,
  });

  @override
  String get _name => 'LencoAuthenticationException';

  /// Whether Lenco refused the caller's IP address, not the API key.
  bool get isIpAddressRefused {
    final text = message.toLowerCase();
    return text.contains('ip address') && text.contains('whitelisted');
  }

  @override
  String toString() => isIpAddressRefused
      ? '${super.toString()}\nLenco only accepts this API key from IP addresses '
            'you have whitelisted, so it cannot work from customers\' devices. '
            'Send requests through your own server: '
            'https://github.com/wamunyima3/lenco_flutter/blob/main/doc/server.md'
      : super.toString();
}

/// The resource does not exist (404, or 400 for an unknown payment).
class LencoNotFoundException extends LencoException {
  /// Creates a not-found exception.
  const LencoNotFoundException(
    super.message, {
    super.statusCode,
    super.errorCode,
    super.response,
    super.method,
    super.endpoint,
    super.requestId,
  });

  @override
  String get _name => 'LencoNotFoundException';
}

/// Too many requests (429).
class LencoRateLimitException extends LencoException {
  /// Creates a rate-limit exception.
  const LencoRateLimitException(
    super.message, {
    super.statusCode,
    super.errorCode,
    super.response,
    super.method,
    super.endpoint,
    super.requestId,
    this.retryAfter,
  });

  /// How long Lenco asked callers to wait, if it said.
  final Duration? retryAfter;

  @override
  String get _name => 'LencoRateLimitException';
}

/// Lenco failed to handle the request (5xx).
class LencoServerException extends LencoException {
  /// Creates a server exception.
  const LencoServerException(
    super.message, {
    super.statusCode,
    super.errorCode,
    super.response,
    super.method,
    super.endpoint,
    super.requestId,
    super.isOutcomeUnknown,
  });

  @override
  String get _name => 'LencoServerException';
}

/// No response arrived: offline, DNS failure, dropped connection or timeout.
class LencoNetworkException extends LencoException {
  /// Creates a network exception.
  const LencoNetworkException(
    super.message, {
    super.method,
    super.endpoint,
    super.cause,
    super.isOutcomeUnknown,
    this.isTimeout = false,
  });

  /// Whether the request timed out.
  final bool isTimeout;

  @override
  String get _name => 'LencoNetworkException';
}

/// A response arrived but did not have the documented shape.
///
/// [response] holds the body, so no information is lost.
class LencoParseException extends LencoException {
  /// Creates a parse exception.
  const LencoParseException(
    super.message, {
    super.statusCode,
    super.response,
    super.method,
    super.endpoint,
    super.requestId,
    super.cause,
    super.isOutcomeUnknown,
  });

  @override
  String get _name => 'LencoParseException';
}
