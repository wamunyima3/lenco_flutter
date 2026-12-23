import 'package:lenco_flutter/src/models/lenco_bank.dart';
import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// One of your Lenco accounts.
class LencoAccount extends LencoModel {
  /// Reads an account from JSON.
  factory LencoAccount.fromJson(Map<String, dynamic> json) =>
      LencoAccount._(json, JsonReader(json, 'Account'));

  LencoAccount._(super.json, JsonReader read)
    : id = read.string('id'),
      details = read.object('details', LencoAccountDetails.fromJson),
      type = read.stringOrNull('type'),
      status = read.stringOrNull('status'),
      createdAt = read.date('createdAt'),
      currency = read.string('currency'),
      availableBalance = read.stringOrNull('availableBalance'),
      ledgerBalance = read.stringOrNull('ledgerBalance');

  /// Pass this as `accountId` when sending money.
  final String id;

  /// Name and number of the account.
  final LencoAccountDetails? details;

  /// Account type, such as `Lenco Merchant`.
  final String? type;

  /// Account status, such as `active`.
  final String? status;

  /// When the account was created.
  final DateTime? createdAt;

  /// Three-letter currency code.
  final String currency;

  /// Money that can be spent, in major units such as `10.75`.
  final String? availableBalance;

  /// Balance including money that is not yet available.
  final String? ledgerBalance;
}

/// The balance of one account.
class LencoBalance extends LencoModel {
  /// Reads a balance from JSON.
  factory LencoBalance.fromJson(Map<String, dynamic> json) =>
      LencoBalance._(json, JsonReader(json, 'Balance'));

  LencoBalance._(super.json, JsonReader read)
    : currency = read.string('currency'),
      availableBalance = read.stringOrNull('availableBalance'),
      ledgerBalance = read.stringOrNull('ledgerBalance');

  /// Three-letter currency code.
  final String currency;

  /// Money that can be spent, in major units such as `10.75`.
  final String? availableBalance;

  /// Balance including money that is not yet available.
  final String? ledgerBalance;
}

/// Who an account belongs to and how to reach it.
///
/// Which fields are set depends on [type].
class LencoAccountDetails extends LencoModel {
  /// Reads account details from JSON.
  factory LencoAccountDetails.fromJson(Map<String, dynamic> json) =>
      LencoAccountDetails._(json, JsonReader(json, 'Account details'));

  LencoAccountDetails._(super.json, JsonReader read)
    : id = read.stringOrNull('id'),
      type = read.stringOrNull('type'),
      accountName = read.stringOrNull('accountName'),
      accountNumber = read.stringOrNull('accountNumber'),
      bank = read.object('bank', LencoBank.fromJson),
      phone = read.stringOrNull('phone'),
      operator = read.stringOrNull('operator'),
      country = read.stringOrNull('country'),
      walletNumber = read.stringOrNull('walletNumber'),
      tillNumber = read.stringOrNull('tillNumber');

  /// Account id, set when the account is one of yours.
  final String? id;

  /// `bank-account`, `mobile-money`, `lenco-merchant` or `lenco-money`.
  final String? type;

  /// Name of the account holder.
  final String? accountName;

  /// Bank account number.
  final String? accountNumber;

  /// The bank, for a bank account.
  final LencoBank? bank;

  /// Phone number, for mobile money.
  final String? phone;

  /// Mobile money operator, such as `mtn`.
  final String? operator;

  /// Two-letter country code in lower case.
  final String? country;

  /// Lenco Money wallet number.
  final String? walletNumber;

  /// Lenco merchant till number.
  final String? tillNumber;
}
