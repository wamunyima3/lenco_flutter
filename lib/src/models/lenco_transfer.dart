import 'package:lenco_flutter/src/models/lenco_account.dart';
import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// Where a transfer is in its life cycle.
enum LencoTransferStatus implements WireEnum {
  /// Being processed.
  pending('pending'),

  /// Delivered.
  successful('successful'),

  /// Not delivered, and will not be.
  failed('failed'),

  /// A status this SDK version does not know. Treat it as unfinished.
  unknown('');

  const LencoTransferStatus(this.value);

  @override
  final String value;

  /// Whether the status can no longer change.
  bool get isFinal => this == successful || this == failed;
}

/// Kind of account that receives a transfer.
enum LencoRecipientType implements WireEnum {
  /// Mobile money.
  mobileMoney('mobile-money'),

  /// Bank account.
  bankAccount('bank-account'),

  /// Lenco Money wallet.
  lencoMoney('lenco-money'),

  /// Lenco merchant till.
  lencoMerchant('lenco-merchant'),

  /// A type this SDK version does not know.
  unknown('');

  const LencoRecipientType(this.value);

  @override
  final String value;
}

/// Money sent from one of your accounts.
class LencoTransfer extends LencoModel {
  /// Reads a transfer from JSON.
  factory LencoTransfer.fromJson(Map<String, dynamic> json) =>
      LencoTransfer._(json, JsonReader(json, 'Transfer'));

  LencoTransfer._(super.json, JsonReader read)
    : id = read.string('id'),
      status = read.wireEnum(
        'status',
        LencoTransferStatus.values,
        unknown: LencoTransferStatus.unknown,
      ),
      amount = read.string('amount'),
      currency = read.string('currency'),
      fee = read.stringOrNull('fee'),
      narration = read.stringOrNull('narration'),
      initiatedAt = read.date('initiatedAt'),
      completedAt = read.date('completedAt'),
      accountId = read.stringOrNull('accountId'),
      creditAccount = read.object(
        'creditAccount',
        LencoAccountDetails.fromJson,
      ),
      reasonForFailure = read.stringOrNull('reasonForFailure'),
      reference = read.stringOrNull('reference'),
      lencoReference = read.stringOrNull('lencoReference'),
      source = read.stringOrNull('source');

  /// Lenco's id for the transfer.
  final String id;

  /// Current status. Lenco answers 200 even for a failed transfer, so always
  /// check this.
  final LencoTransferStatus status;

  /// Amount in major units.
  final String amount;

  /// Three-letter currency code.
  final String currency;

  /// Lenco's fee.
  final String? fee;

  /// Description.
  final String? narration;

  /// When the transfer was requested.
  final DateTime? initiatedAt;

  /// When the transfer finished.
  final DateTime? completedAt;

  /// The account that was debited.
  final String? accountId;

  /// The account that was credited.
  final LencoAccountDetails? creditAccount;

  /// Why the transfer failed, when it did.
  final String? reasonForFailure;

  /// The reference you supplied.
  final String? reference;

  /// Lenco's own reference.
  final String? lencoReference;

  /// Where the transfer was started: `api` or `banking-app`.
  final String? source;
}

/// A saved recipient. Reuse its [id] instead of repeating account details.
class LencoTransferRecipient extends LencoModel {
  /// Reads a recipient from JSON.
  factory LencoTransferRecipient.fromJson(Map<String, dynamic> json) =>
      LencoTransferRecipient._(json, JsonReader(json, 'Transfer recipient'));

  LencoTransferRecipient._(super.json, JsonReader read)
    : id = read.string('id'),
      type = read.wireEnum(
        'type',
        LencoRecipientType.values,
        unknown: LencoRecipientType.unknown,
      ),
      currency = read.stringOrNull('currency'),
      country = read.stringOrNull('country'),
      details = read.object('details', LencoAccountDetails.fromJson);

  /// Pass this as `transferRecipientId`.
  final String id;

  /// Kind of account.
  final LencoRecipientType type;

  /// Three-letter currency code.
  final String? currency;

  /// Two-letter country code in lower case.
  final String? country;

  /// Name and number of the account.
  final LencoAccountDetails? details;
}
