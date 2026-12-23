/// Helpers for phone numbers.
abstract final class LencoPhone {
  static const _callingCodes = {'zm': '260', 'mw': '265'};

  /// Converts a number to the local format in Lenco's docs: `0971111111`.
  ///
  /// Accepts `+260 97 111 1111`, `260971111111`, `971111111` and
  /// `0971111111`. Anything else is returned with only its digits, so Lenco
  /// can validate it.
  static String normalize(String phone, {String country = 'zm'}) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    final code = _callingCodes[country.toLowerCase()];
    if (code == null) return digits;
    if (digits.startsWith('00$code')) digits = digits.substring(2);
    if (digits.startsWith(code) && digits.length == code.length + 9) {
      return '0${digits.substring(code.length)}';
    }
    if (digits.length == 9 && !digits.startsWith('0')) return '0$digits';
    return digits;
  }

  /// Whether [phone] looks like a complete number for [country].
  static bool isValid(String phone, {String country = 'zm'}) =>
      RegExp(r'^0\d{9}$').hasMatch(normalize(phone, country: country));
}
