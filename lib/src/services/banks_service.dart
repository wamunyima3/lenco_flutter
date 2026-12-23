import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_bank.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';

/// Lists banks and other financial institutions.
class LencoBanksService {
  /// Creates the service.
  const LencoBanksService(this._http);

  final LencoHttpClient _http;

  /// Lists banks, optionally only those in [country], such as `zm`.
  Future<LencoPage<LencoBank>> getBanks({String? country}) async {
    final response = await _http.get(
      'banks',
      query: {'country': country?.toLowerCase()},
    );
    return response.page(LencoBank.fromJson);
  }
}
