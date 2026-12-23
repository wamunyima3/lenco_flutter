import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/models/lenco_settlement.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// Who pays Lenco's fee.
enum LencoFeeBearer implements WireEnum {
  /// You do.
  merchant('merchant'),

  /// Your customer does.
  customer('customer');

  const LencoFeeBearer(this.value);

  @override
  final String value;
}

/// How a collection was paid.
enum LencoCollectionType implements WireEnum {
  /// Debit or credit card.
  card('card'),

  /// Mobile money.
  mobileMoney('mobile-money'),

  /// Bank account.
  bankAccount('bank-account'),

  /// Not decided yet, or unknown to this SDK version.
  unknown('');

  const LencoCollectionType(this.value);

  @override
  final String value;
}

/// Where a collection is in its life cycle.
enum LencoCollectionStatus implements WireEnum {
  /// Being processed.
  pending('pending'),

  /// Paid.
  successful('successful'),

  /// Not paid, and will not be.
  failed('failed'),

  /// Waiting for the customer to approve on their phone.
  payOffline('pay-offline'),

  /// Waiting for a one-time password.
  otpRequired('otp-required'),

  /// Waiting for the customer to authorize the card. Open
  /// [LencoCollection.authorizationUrl].
  threeDsAuthRequired('3ds-auth-required'),

  /// A status this SDK version does not know. Treat it as unfinished.
  unknown('');

  const LencoCollectionStatus(this.value);

  @override
  final String value;

  /// Whether the status can no longer change.
  bool get isFinal => this == successful || this == failed;
}

/// A payment you requested from a customer.
class LencoCollection extends LencoModel {
  /// Reads a collection from JSON.
  factory LencoCollection.fromJson(Map<String, dynamic> json) =>
      LencoCollection._(json, JsonReader(json, 'Collection'));

  LencoCollection._(super.json, JsonReader read)
    : id = read.string('id'),
      status = read.wireEnum(
        'status',
        LencoCollectionStatus.values,
        unknown: LencoCollectionStatus.unknown,
      ),
      type = read.wireEnum(
        'type',
        LencoCollectionType.values,
        unknown: LencoCollectionType.unknown,
      ),
      amount = read.string('amount'),
      currency = read.string('currency'),
      fee = read.stringOrNull('fee'),
      bearer = read.stringOrNull('bearer'),
      reference = read.stringOrNull('reference'),
      lencoReference = read.stringOrNull('lencoReference'),
      source = read.stringOrNull('source'),
      reasonForFailure = read.stringOrNull('reasonForFailure'),
      initiatedAt = read.date('initiatedAt'),
      completedAt = read.date('completedAt'),
      settlementStatus = read.stringOrNull('settlementStatus'),
      settlement = read.object('settlement', LencoSettlement.fromJson),
      mobileMoneyDetails = read.object(
        'mobileMoneyDetails',
        LencoMobileMoneyDetails.fromJson,
      ),
      cardDetails = read.object('cardDetails', LencoCardDetails.fromJson),
      authorizationUrl = _authorizationUrl(json['meta']);

  static Uri? _authorizationUrl(Object? meta) => switch (meta) {
    {'authorization': {'redirect': final String url}} => Uri.tryParse(url),
    _ => null,
  };

  /// Lenco's id for the collection.
  final String id;

  /// Current status. The original text is in `raw['status']`.
  final LencoCollectionStatus status;

  /// How the customer pays.
  final LencoCollectionType type;

  /// Amount in major units, such as `10.75`.
  final String amount;

  /// Three-letter currency code.
  final String currency;

  /// Lenco's fee, once known.
  final String? fee;

  /// Who pays the fee: `merchant` or `customer`.
  final String? bearer;

  /// The reference you supplied.
  final String? reference;

  /// Lenco's own reference.
  final String? lencoReference;

  /// Where the collection was started: `api` or `banking-app`.
  final String? source;

  /// Why the payment failed, when it did.
  final String? reasonForFailure;

  /// When the collection was requested.
  final DateTime? initiatedAt;

  /// When the collection finished.
  final DateTime? completedAt;

  /// `pending`, `settled`, or null.
  final String? settlementStatus;

  /// How the money reached your account, once it has.
  final LencoSettlement? settlement;

  /// Payer details for mobile money.
  final LencoMobileMoneyDetails? mobileMoneyDetails;

  /// Masked card details for card payments.
  final LencoCardDetails? cardDetails;

  /// Where to send the customer when [status] is
  /// [LencoCollectionStatus.threeDsAuthRequired].
  final Uri? authorizationUrl;
}

/// The mobile money account that paid.
class LencoMobileMoneyDetails extends LencoModel {
  /// Reads mobile money details from JSON.
  factory LencoMobileMoneyDetails.fromJson(Map<String, dynamic> json) =>
      LencoMobileMoneyDetails._(json, JsonReader(json, 'Mobile money details'));

  LencoMobileMoneyDetails._(super.json, JsonReader read)
    : country = read.stringOrNull('country'),
      phone = read.stringOrNull('phone'),
      operator = read.stringOrNull('operator'),
      accountName = read.stringOrNull('accountName'),
      operatorTransactionId = read.stringOrNull('operatorTransactionId');

  /// Two-letter country code in lower case.
  final String? country;

  /// Phone number that paid.
  final String? phone;

  /// Mobile money operator, such as `mtn`.
  final String? operator;

  /// Name registered to the phone number.
  final String? accountName;

  /// The operator's id for the payment.
  final String? operatorTransactionId;
}

/// The card that paid, with only its safe digits.
class LencoCardDetails extends LencoModel {
  /// Reads card details from JSON.
  factory LencoCardDetails.fromJson(Map<String, dynamic> json) =>
      LencoCardDetails._(json, JsonReader(json, 'Card details'));

  LencoCardDetails._(super.json, JsonReader read)
    : firstName = read.stringOrNull('firstName'),
      lastName = read.stringOrNull('lastName'),
      bin = read.stringOrNull('bin'),
      last4 = read.stringOrNull('last4'),
      cardType = read.stringOrNull('cardType');

  /// Cardholder's first name.
  final String? firstName;

  /// Cardholder's last name.
  final String? lastName;

  /// First six digits.
  final String? bin;

  /// Last four digits.
  final String? last4;

  /// Card brand, such as `Mastercard`.
  final String? cardType;
}
