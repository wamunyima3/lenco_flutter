import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';
import 'package:lenco_flutter/src/models/lenco_transfer.dart';
import 'package:lenco_flutter/src/models/mobile_money_operator.dart';
import 'package:lenco_flutter/src/utils/lenco_phone.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';

/// Sends money from your accounts.
///
/// Amounts are in major units: `10.75` means ten kwacha and 75 ngwee. A
/// returned transfer can still be pending or failed, so check its status.
class LencoTransfersService {
  /// Creates the service.
  const LencoTransfersService(this._http);

  final LencoHttpClient _http;

  /// Sends to a bank account.
  ///
  /// Pass either [transferRecipientId], or both [accountNumber] and [bankId].
  Future<LencoTransfer> transferToBankAccount({
    required String accountId,
    required num amount,
    required String reference,
    String? narration,
    String? transferRecipientId,
    String? accountNumber,
    String? bankId,
    String? country,
  }) {
    _checkRecipient(transferRecipientId, {
      'accountNumber': accountNumber,
      'bankId': bankId,
    });
    return _transfer('bank-account', accountId, amount, reference, narration, {
      'transferRecipientId': transferRecipientId,
      'accountNumber': accountNumber,
      'bankId': bankId,
      'country': country?.toLowerCase(),
    });
  }

  /// Sends to a mobile money account in Zambia (`zm`) or Malawi (`mw`).
  ///
  /// Pass either [transferRecipientId], or both [phone] and [operator].
  Future<LencoTransfer> transferToMobileMoney({
    required String accountId,
    required num amount,
    required String reference,
    String? narration,
    String? transferRecipientId,
    String? phone,
    MobileMoneyOperator? operator,
    String country = 'zm',
  }) {
    _checkRecipient(transferRecipientId, {
      'phone': phone,
      'operator': operator?.value,
    });
    return _transfer('mobile-money', accountId, amount, reference, narration, {
      'transferRecipientId': transferRecipientId,
      'phone': phone == null
          ? null
          : LencoPhone.normalize(phone, country: country),
      'operator': operator?.value,
      'country': country.toLowerCase(),
    });
  }

  /// Sends to a Lenco merchant till.
  ///
  /// Pass either [transferRecipientId] or [tillNumber].
  Future<LencoTransfer> transferToLencoMerchant({
    required String accountId,
    required num amount,
    required String reference,
    String? narration,
    String? transferRecipientId,
    String? tillNumber,
  }) {
    _checkRecipient(transferRecipientId, {'tillNumber': tillNumber});
    return _transfer(
      'lenco-merchant',
      accountId,
      amount,
      reference,
      narration,
      {'transferRecipientId': transferRecipientId, 'tillNumber': tillNumber},
    );
  }

  /// Moves money between two of your own accounts.
  Future<LencoTransfer> transferBetweenAccounts({
    required String accountId,
    required String creditAccountId,
    required num amount,
    required String reference,
    String? narration,
  }) => _transfer('account', accountId, amount, reference, narration, {
    'creditAccountId': creditAccountId,
  });

  /// Lists transfers, optionally filtered.
  Future<LencoPage<LencoTransfer>> getTransfers({
    int? page,
    DateTime? from,
    DateTime? to,
    String? search,
    String? accountId,
    String? transferRecipientId,
    LencoRecipientType? type,
    LencoTransferStatus? status,
    String? country,
  }) async {
    final response = await _http.get(
      'transfers',
      query: {
        'page': page,
        'from': RequestValues.date(from),
        'to': RequestValues.date(to),
        'search': search,
        'accountId': accountId,
        'transferRecipientId': transferRecipientId,
        'type': type?.value,
        'status': status?.value,
        'country': country?.toLowerCase(),
      },
    );
    return response.page(LencoTransfer.fromJson);
  }

  /// Gets a transfer by Lenco's id.
  Future<LencoTransfer> getTransferById(String id) async {
    final response = await _http.get(
      'transfers/${RequestValues.pathSegment(id, 'id')}',
    );
    return response.object(LencoTransfer.fromJson);
  }

  /// Gets a transfer by your [reference].
  ///
  /// Use this to find out what happened when sending a transfer failed with
  /// `isOutcomeUnknown`.
  Future<LencoTransfer> getTransferStatus(String reference) async {
    final response = await _http.get(
      'transfers/status/${RequestValues.pathSegment(reference, 'reference')}',
    );
    return response.object(LencoTransfer.fromJson);
  }

  Future<LencoTransfer> _transfer(
    String type,
    String accountId,
    num amount,
    String reference,
    String? narration,
    Map<String, Object?> recipient,
  ) async {
    final response = await _http.post(
      'transfers/$type',
      body: {
        'accountId': accountId,
        'amount': RequestValues.amount(amount),
        'reference': RequestValues.reference(reference),
        'narration': narration,
        ...recipient,
      },
    );
    return response.object(LencoTransfer.fromJson);
  }

  static void _checkRecipient(String? id, Map<String, String?> details) {
    final isComplete = details.values.every((v) => v != null && v.isNotEmpty);
    if (id == null && !isComplete) {
      throw ArgumentError(
        'Pass transferRecipientId, or ${details.keys.join(' and ')}.',
      );
    }
  }
}
