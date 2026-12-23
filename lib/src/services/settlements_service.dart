import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_collection.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';
import 'package:lenco_flutter/src/models/lenco_settlement.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';

/// Reads payouts of your collections.
class LencoSettlementsService {
  /// Creates the service.
  const LencoSettlementsService(this._http);

  final LencoHttpClient _http;

  /// Lists settlements, optionally filtered.
  ///
  /// [type] is `instant` or `next-day`.
  Future<LencoPage<LencoSettlement>> getSettlements({
    int? page,
    DateTime? from,
    DateTime? to,
    LencoSettlementStatus? status,
    String? type,
    LencoCollectionType? collectionType,
    String? country,
  }) async {
    final response = await _http.get(
      'settlements',
      query: {
        'page': page,
        'from': RequestValues.date(from),
        'to': RequestValues.date(to),
        'status': status?.value,
        'type': type,
        'collectionType': collectionType?.value,
        'country': country?.toLowerCase(),
      },
    );
    return response.page(LencoSettlement.fromJson);
  }

  /// Gets one settlement.
  Future<LencoSettlement> getSettlementById(String id) async {
    final response = await _http.get(
      'settlements/${RequestValues.pathSegment(id, 'id')}',
    );
    return response.object(LencoSettlement.fromJson);
  }
}
