import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_account.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';

/// Reads your accounts and balances.
class LencoAccountsService {
  /// Creates the service.
  const LencoAccountsService(this._http);

  final LencoHttpClient _http;

  /// Lists your accounts.
  Future<LencoPage<LencoAccount>> getAccounts({int? page}) async {
    final response = await _http.get('accounts', query: {'page': page});
    return response.page(LencoAccount.fromJson);
  }

  /// Gets one account.
  Future<LencoAccount> getAccountById(String id) async {
    final response = await _http.get(
      'accounts/${RequestValues.pathSegment(id, 'id')}',
    );
    return response.object(LencoAccount.fromJson);
  }

  /// Gets the balance of one account.
  Future<LencoBalance> getAccountBalance(String id) async {
    final response = await _http.get(
      'accounts/${RequestValues.pathSegment(id, 'id')}/balance',
    );
    return response.object(LencoBalance.fromJson);
  }
}
