import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_account.dart';
import 'package:lenco_flutter/src/models/mobile_money_operator.dart';
import 'package:lenco_flutter/src/utils/lenco_phone.dart';

/// Looks up who an account belongs to. Do this before sending money.
class LencoResolveService {
  /// Creates the service.
  const LencoResolveService(this._http);

  final LencoHttpClient _http;

  /// Looks up a bank account. Get [bankId] from the banks service.
  Future<LencoAccountDetails> bankAccount({
    required String accountNumber,
    required String bankId,
    String? country,
  }) => _resolve('bank-account', {
    'accountNumber': accountNumber,
    'bankId': bankId,
    'country': country?.toLowerCase(),
  });

  /// Looks up a mobile money account.
  Future<LencoAccountDetails> mobileMoney({
    required String phone,
    required MobileMoneyOperator operator,
    String country = 'zm',
  }) => _resolve('mobile-money', {
    'phone': LencoPhone.normalize(phone, country: country),
    'operator': operator.value,
    'country': country.toLowerCase(),
  });

  /// Looks up a Lenco merchant till.
  Future<LencoAccountDetails> lencoMerchant({required String tillNumber}) =>
      _resolve('lenco-merchant', {'tillNumber': tillNumber});

  Future<LencoAccountDetails> _resolve(
    String type,
    Map<String, Object?> body,
  ) async {
    final response = await _http.post(
      'resolve/$type',
      body: body,
      isRepeatable: true,
    );
    return response.object(LencoAccountDetails.fromJson);
  }
}
