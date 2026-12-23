import 'package:lenco_flutter/src/models/lenco_collection.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';
import 'package:meta/meta.dart';

/// Everything needed to charge a card.
///
/// Handling card numbers requires PCI DSS certification. The SDK encrypts
/// this before it leaves the device and never logs it.
@immutable
class LencoCardPayment {
  /// Describes a card payment.
  const LencoCardPayment({
    required this.amount,
    required this.currency,
    required this.reference,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.billing,
    required this.card,
    this.bearer,
    this.redirectUrl,
  });

  /// Amount in major units: `10.75` means ten kwacha and 75 ngwee.
  final num amount;

  /// Three-letter currency code, such as `ZMW` or `USD`.
  final String currency;

  /// Your unique reference. Letters, digits, `-`, `.` and `_` only.
  final String reference;

  /// Customer's email address.
  final String email;

  /// Customer's first name.
  final String firstName;

  /// Customer's last name.
  final String lastName;

  /// Customer's billing address.
  final LencoBillingAddress billing;

  /// The card to charge.
  final LencoCard card;

  /// Who pays the fee. Defaults to your dashboard setting.
  final LencoFeeBearer? bearer;

  /// Where to send the customer after card authorization.
  final Uri? redirectUrl;

  /// The payload Lenco expects, before encryption.
  Map<String, Object?> toJson() => {
    'reference': RequestValues.reference(reference),
    'email': email,
    'amount': '${RequestValues.amount(amount)}',
    'currency': currency.toUpperCase(),
    if (bearer != null) 'bearer': bearer!.value,
    'customer': {'firstName': firstName, 'lastName': lastName},
    'billing': billing.toJson(),
    'card': card.toJson(),
    if (redirectUrl != null) 'redirectUrl': '$redirectUrl',
  };

  @override
  String toString() => 'LencoCardPayment($reference, $amount $currency)';
}

/// A customer's billing address.
@immutable
class LencoBillingAddress {
  /// Describes a billing address.
  const LencoBillingAddress({
    required this.streetAddress,
    required this.city,
    required this.postalCode,
    required this.country,
    this.state,
  });

  /// Street address.
  final String streetAddress;

  /// City or town.
  final String city;

  /// Postal code.
  final String postalCode;

  /// Two-letter country code, such as `ZM`.
  final String country;

  /// State or province. Use the two-letter code for the US and Canada.
  final String? state;

  /// The JSON Lenco expects.
  Map<String, Object?> toJson() => {
    'streetAddress': streetAddress,
    'city': city,
    if (state != null) 'state': state,
    'postalCode': postalCode,
    'country': country.toUpperCase(),
  };
}

/// Card details. They are never included in [toString].
@immutable
class LencoCard {
  /// Describes a card. Spaces in [number] are ignored, and [expiryYear] may
  /// have two or four digits.
  const LencoCard({
    required this.number,
    required this.expiryMonth,
    required this.expiryYear,
    required this.cvv,
  });

  /// Card number.
  final String number;

  /// Expiry month, from 1 to 12.
  final int expiryMonth;

  /// Expiry year.
  final int expiryYear;

  /// Security code.
  final String cvv;

  /// Whether [number] has a plausible length and a valid check digit.
  static bool isValidNumber(String number) {
    final digits = number.replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp(r'^\d{12,19}$').hasMatch(digits)) return false;
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      final digit = int.parse(digits[digits.length - 1 - i]);
      final value = i.isOdd ? digit * 2 : digit;
      sum += value > 9 ? value - 9 : value;
    }
    return sum % 10 == 0;
  }

  /// The JSON Lenco expects.
  Map<String, Object?> toJson() => {
    'number': number.replaceAll(RegExp(r'\D'), ''),
    'expiryMonth': '$expiryMonth'.padLeft(2, '0'),
    'expiryYear': '${expiryYear < 100 ? 2000 + expiryYear : expiryYear}',
    'cvv': cvv,
  };

  @override
  String toString() => 'LencoCard(***)';
}
