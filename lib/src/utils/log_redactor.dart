/// Hides sensitive values before they reach a log.
abstract final class LogRedactor {
  static const _sensitive = {
    'accountname',
    'accountnumber',
    'authorization',
    'billing',
    'card',
    'carddetails',
    'customer',
    'cvv',
    'email',
    'encryptedpayload',
    'number',
    'otp',
    'phone',
    'redirect',
    'tillnumber',
    'walletnumber',
  };

  /// Returns a copy of a JSON [value] with sensitive fields replaced by `***`.
  static Object? redact(Object? value) => switch (value) {
    final Map<Object?, Object?> map => {
      for (final MapEntry(:key, :value) in map.entries)
        '$key': value != null && _sensitive.contains('$key'.toLowerCase())
            ? '***'
            : redact(value),
    },
    final List<Object?> list => [for (final item in list) redact(item)],
    _ => value,
  };
}
