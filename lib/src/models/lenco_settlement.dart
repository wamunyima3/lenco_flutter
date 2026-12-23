import 'package:lenco_flutter/src/models/lenco_collection.dart';
import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// Whether settled money has reached your account.
enum LencoSettlementStatus implements WireEnum {
  /// On its way.
  pending('pending'),

  /// In your account.
  settled('settled'),

  /// A status this SDK version does not know.
  unknown('');

  const LencoSettlementStatus(this.value);

  @override
  final String value;
}

/// A payout of a collection into your account.
class LencoSettlement extends LencoModel {
  /// Reads a settlement from JSON.
  factory LencoSettlement.fromJson(Map<String, dynamic> json) =>
      LencoSettlement._(json, JsonReader(json, 'Settlement'));

  LencoSettlement._(super.json, JsonReader read)
    : id = read.string('id'),
      status = read.wireEnum(
        'status',
        LencoSettlementStatus.values,
        unknown: LencoSettlementStatus.unknown,
      ),
      amountSettled = read.string('amountSettled'),
      currency = read.string('currency'),
      type = read.stringOrNull('type'),
      accountId = read.stringOrNull('accountId'),
      createdAt = read.date('createdAt'),
      settledAt = read.date('settledAt'),
      collection = read.object('collection', LencoCollection.fromJson);

  /// Lenco's id for the settlement.
  final String id;

  /// Current status.
  final LencoSettlementStatus status;

  /// Amount after fees, in major units.
  final String amountSettled;

  /// Three-letter currency code.
  final String currency;

  /// `instant` or `next-day`.
  final String? type;

  /// The account that received the money.
  final String? accountId;

  /// When the settlement was created.
  final DateTime? createdAt;

  /// When the money arrived.
  final DateTime? settledAt;

  /// The collection being settled. Set by the settlement endpoints.
  final LencoCollection? collection;
}
