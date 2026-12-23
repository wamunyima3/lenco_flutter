import 'dart:math';

/// Checks request values before they are sent.
abstract final class RequestValues {
  /// Returns [amount] if it is positive with at most two decimal places.
  static num amount(num amount) {
    final rounded = (amount * 100).roundToDouble() / 100;
    if (!amount.isFinite || amount <= 0 || (rounded - amount).abs() > 1e-9) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Must be positive with at most two decimal places',
      );
    }
    return amount is int ? amount : rounded;
  }

  /// Returns [reference] if it only has characters Lenco allows.
  static String reference(String reference) {
    if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(reference)) {
      throw ArgumentError.value(
        reference,
        'reference',
        'Only letters, digits, "-", "." and "_" are allowed',
      );
    }
    return reference;
  }

  /// Escapes [value] for use as one segment of a URL path.
  static String pathSegment(String value, String name) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, name, 'Must not be empty');
    }
    return Uri.encodeComponent(value);
  }

  /// Formats [date] as `YYYY-MM-DD`.
  static String? date(DateTime? date) =>
      date?.toIso8601String().substring(0, 10);
}

/// Creates references for collections and transfers.
abstract final class LencoReference {
  static const _alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';

  /// Returns a unique reference that starts with [prefix].
  ///
  /// Save it before you send the request, so you can look the payment up if
  /// the connection drops.
  static String generate([String prefix = 'ref']) {
    final random = Random.secure();
    final suffix = [
      for (var i = 0; i < 12; i++) _alphabet[random.nextInt(_alphabet.length)],
    ].join();
    final time = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    return RequestValues.reference('$prefix-$time-$suffix');
  }
}
