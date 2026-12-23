import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';
import 'package:lenco_flutter/src/models/lenco_transfer.dart';
import 'package:lenco_flutter/src/models/mobile_money_operator.dart';
import 'package:lenco_flutter/src/utils/lenco_phone.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';

/// Saves recipients so you can pay them again.
class LencoTransferRecipientsService {
  /// Creates the service.
  const LencoTransferRecipientsService(this._http);

  final LencoHttpClient _http;

  /// Lists saved recipients, optionally filtered.
  Future<LencoPage<LencoTransferRecipient>> getRecipients({
    int? page,
    LencoRecipientType? type,
    String? country,
  }) async {
    final response = await _http.get(
      'transfer-recipients',
      query: {
        'page': page,
        'type': type?.value,
        'country': country?.toLowerCase(),
      },
    );
    return response.page(LencoTransferRecipient.fromJson);
  }

  /// Gets one saved recipient.
  Future<LencoTransferRecipient> getRecipientById(String id) async {
    final response = await _http.get(
      'transfer-recipients/${RequestValues.pathSegment(id, 'id')}',
    );
    return response.object(LencoTransferRecipient.fromJson);
  }

  /// Saves a bank account. Get [bankId] from the banks service.
  Future<LencoTransferRecipient> createBankAccountRecipient({
    required String accountNumber,
    required String bankId,
    String? country,
  }) => _create('bank-account', {
    'accountNumber': accountNumber,
    'bankId': bankId,
    'country': country?.toLowerCase(),
  });

  /// Saves a mobile money account.
  Future<LencoTransferRecipient> createMobileMoneyRecipient({
    required String phone,
    required MobileMoneyOperator operator,
    String country = 'zm',
  }) => _create('mobile-money', {
    'phone': LencoPhone.normalize(phone, country: country),
    'operator': operator.value,
    'country': country.toLowerCase(),
  });

  /// Saves a Lenco merchant till.
  Future<LencoTransferRecipient> createLencoMerchantRecipient({
    required String tillNumber,
  }) => _create('lenco-merchant', {'tillNumber': tillNumber});

  Future<LencoTransferRecipient> _create(
    String type,
    Map<String, Object?> body,
  ) async {
    final response = await _http.post('transfer-recipients/$type', body: body);
    return response.object(LencoTransferRecipient.fromJson);
  }
}
