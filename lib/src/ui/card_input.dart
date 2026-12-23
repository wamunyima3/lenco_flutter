import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:meta/meta.dart';

/// Everything a checkout can ask the customer to type.
enum LencoCheckoutField {
  /// Mobile money number.
  phone,

  /// Card number.
  cardNumber,

  /// Card expiry date, as `MM/YY`.
  cardExpiry,

  /// Card security code.
  cardCvv,

  /// Email address.
  email,

  /// First name.
  firstName,

  /// Last name.
  lastName,

  /// Street address.
  streetAddress,

  /// City or town.
  city,

  /// Postal code.
  postalCode,

  /// Two-letter country code.
  country,
}

/// Details about the customer that you already know.
///
/// The card form only asks for what is missing.
@immutable
class LencoPayer {
  /// Describes the customer.
  const LencoPayer({this.email, this.firstName, this.lastName, this.billing});

  /// Email address.
  final String? email;

  /// First name.
  final String? firstName;

  /// Last name.
  final String? lastName;

  /// Billing address.
  final LencoBillingAddress? billing;

  /// The fields a card payment still needs from the customer.
  List<LencoCheckoutField> get missingCardFields => [
    LencoCheckoutField.cardNumber,
    LencoCheckoutField.cardExpiry,
    LencoCheckoutField.cardCvv,
    if ((email ?? '').isEmpty) LencoCheckoutField.email,
    if ((firstName ?? '').isEmpty) LencoCheckoutField.firstName,
    if ((lastName ?? '').isEmpty) LencoCheckoutField.lastName,
    if (billing == null) ...[
      LencoCheckoutField.streetAddress,
      LencoCheckoutField.city,
      LencoCheckoutField.postalCode,
      LencoCheckoutField.country,
    ],
  ];
}

/// What the customer has typed into the card form.
@immutable
class LencoCardInput {
  /// Creates the input. All fields start empty.
  const LencoCardInput({
    this.number = '',
    this.expiry = '',
    this.cvv = '',
    this.email = '',
    this.firstName = '',
    this.lastName = '',
    this.streetAddress = '',
    this.city = '',
    this.postalCode = '',
    this.country = '',
  });

  /// Card number, with or without spaces.
  final String number;

  /// Expiry date as `MM/YY`.
  final String expiry;

  /// Security code.
  final String cvv;

  /// Email address.
  final String email;

  /// First name.
  final String firstName;

  /// Last name.
  final String lastName;

  /// Street address.
  final String streetAddress;

  /// City or town.
  final String city;

  /// Postal code.
  final String postalCode;

  /// Two-letter country code.
  final String country;

  /// Reads `MM/YY`. Returns null if it is not a real month or has passed.
  static ({int month, int year})? parseExpiry(String text, {DateTime? now}) {
    final match = RegExp(r'^\s*(\d{1,2})\s*/?\s*(\d{2})\s*$').firstMatch(text);
    if (match == null) return null;
    final month = int.parse(match[1]!);
    final year = 2000 + int.parse(match[2]!);
    if (month < 1 || month > 12) return null;
    // A card works until the last day of its expiry month.
    final firstInvalidDay = DateTime(year, month + 1);
    if (!(now ?? DateTime.now()).isBefore(firstInvalidDay)) return null;
    return (month: month, year: year);
  }

  /// The text typed into [field].
  String operator [](LencoCheckoutField field) => switch (field) {
    LencoCheckoutField.phone => '',
    LencoCheckoutField.cardNumber => number,
    LencoCheckoutField.cardExpiry => expiry,
    LencoCheckoutField.cardCvv => cvv,
    LencoCheckoutField.email => email,
    LencoCheckoutField.firstName => firstName,
    LencoCheckoutField.lastName => lastName,
    LencoCheckoutField.streetAddress => streetAddress,
    LencoCheckoutField.city => city,
    LencoCheckoutField.postalCode => postalCode,
    LencoCheckoutField.country => country,
  };

  /// A copy where [field] holds [text].
  LencoCardInput withField(LencoCheckoutField field, String text) {
    String pick(LencoCheckoutField other) =>
        other == field ? text : this[other];
    return LencoCardInput(
      number: pick(LencoCheckoutField.cardNumber),
      expiry: pick(LencoCheckoutField.cardExpiry),
      cvv: pick(LencoCheckoutField.cardCvv),
      email: pick(LencoCheckoutField.email),
      firstName: pick(LencoCheckoutField.firstName),
      lastName: pick(LencoCheckoutField.lastName),
      streetAddress: pick(LencoCheckoutField.streetAddress),
      city: pick(LencoCheckoutField.city),
      postalCode: pick(LencoCheckoutField.postalCode),
      country: pick(LencoCheckoutField.country),
    );
  }

  /// A copy without the card number, expiry date and security code.
  LencoCardInput withoutCard() => LencoCardInput(
    email: email,
    firstName: firstName,
    lastName: lastName,
    streetAddress: streetAddress,
    city: city,
    postalCode: postalCode,
    country: country,
  );

  /// Whether the text in [field] is plausible.
  bool isValid(LencoCheckoutField field) {
    final text = this[field].trim();
    return switch (field) {
      LencoCheckoutField.cardNumber => LencoCard.isValidNumber(text),
      LencoCheckoutField.cardExpiry => parseExpiry(text) != null,
      LencoCheckoutField.cardCvv => RegExp(r'^\d{3,4}$').hasMatch(text),
      LencoCheckoutField.email => RegExp(r'^\S+@\S+$').hasMatch(text),
      LencoCheckoutField.country => RegExp(r'^[A-Za-z]{2}$').hasMatch(text),
      _ => text.isNotEmpty,
    };
  }

  /// Whether every field Lenco needs is present and plausible.
  bool isComplete(LencoPayer payer) => payer.missingCardFields.every(isValid);

  /// Combines the input with what is known about the [payer].
  LencoCardPayment toPayment({
    required num amount,
    required String currency,
    required String reference,
    required LencoPayer payer,
    Uri? redirectUrl,
  }) {
    final date = parseExpiry(expiry);
    if (date == null) {
      throw ArgumentError.value('***', 'expiry', 'Not a valid date');
    }
    String known(String? value, String typed) =>
        value == null || value.isEmpty ? typed.trim() : value;
    return LencoCardPayment(
      amount: amount,
      currency: currency,
      reference: reference,
      email: known(payer.email, email),
      firstName: known(payer.firstName, firstName),
      lastName: known(payer.lastName, lastName),
      billing:
          payer.billing ??
          LencoBillingAddress(
            streetAddress: streetAddress.trim(),
            city: city.trim(),
            postalCode: postalCode.trim(),
            country: country.trim(),
          ),
      card: LencoCard(
        number: number,
        expiryMonth: date.month,
        expiryYear: date.year,
        cvv: cvv.trim(),
      ),
      redirectUrl: redirectUrl,
    );
  }

  @override
  String toString() => 'LencoCardInput(***)';
}
