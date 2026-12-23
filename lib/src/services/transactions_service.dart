import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';
import 'package:lenco_flutter/src/models/lenco_transaction.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';

/// Reads the history of your accounts.
class LencoTransactionsService {
  /// Creates the service.
  const LencoTransactionsService(this._http);

  final LencoHttpClient _http;

  /// Lists transactions, optionally filtered.
  Future<LencoPage<LencoTransaction>> getTransactions({
    int? page,
    LencoTransactionType? type,
    DateTime? from,
    DateTime? to,
    String? search,
    String? accountId,
  }) async {
    final response = await _http.get(
      'transactions',
      query: {
        'page': page,
        'type': type?.value,
        'from': RequestValues.date(from),
        'to': RequestValues.date(to),
        'search': search,
        'accountId': accountId,
      },
    );
    return response.page(LencoTransaction.fromJson);
  }

  /// Gets one transaction.
  Future<LencoTransaction> getTransactionById(String id) async {
    final response = await _http.get(
      'transactions/${RequestValues.pathSegment(id, 'id')}',
    );
    return response.object(LencoTransaction.fromJson);
  }
}
