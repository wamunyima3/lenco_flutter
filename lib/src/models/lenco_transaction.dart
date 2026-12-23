import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// Direction of a transaction.
enum LencoTransactionType implements WireEnum {
  /// Money came in.
  credit('credit'),

  /// Money went out.
  debit('debit'),

  /// A type this SDK version does not know.
  unknown('');

  const LencoTransactionType(this.value);

  @override
  final String value;
}

/// One line of an account's history.
class LencoTransaction extends LencoModel {
  /// Reads a transaction from JSON.
  factory LencoTransaction.fromJson(Map<String, dynamic> json) =>
      LencoTransaction._(json, JsonReader(json, 'Transaction'));

  LencoTransaction._(super.json, JsonReader read)
    : id = read.string('id'),
      type = read.wireEnum(
        'type',
        LencoTransactionType.values,
        unknown: LencoTransactionType.unknown,
      ),
      amount = read.string('amount'),
      currency = read.string('currency'),
      narration = read.stringOrNull('narration'),
      datetime = read.date('datetime'),
      accountId = read.stringOrNull('accountId'),
      balance = read.stringOrNull('balance');

  /// Lenco's id for the transaction.
  final String id;

  /// Direction.
  final LencoTransactionType type;

  /// Amount in major units.
  final String amount;

  /// Three-letter currency code.
  final String currency;

  /// Description.
  final String? narration;

  /// When it happened.
  final DateTime? datetime;

  /// The account it belongs to.
  final String? accountId;

  /// Account balance afterwards.
  final String? balance;
}
