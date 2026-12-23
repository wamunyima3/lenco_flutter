import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/crypto/jwe_encryptor.dart';
import 'package:lenco_flutter/src/models/lenco_card_payment.dart';
import 'package:lenco_flutter/src/models/lenco_collection.dart';
import 'package:lenco_flutter/src/models/lenco_page.dart';
import 'package:lenco_flutter/src/models/mobile_money_operator.dart';
import 'package:lenco_flutter/src/services/collection_poller.dart';
import 'package:lenco_flutter/src/services/encryption_service.dart';
import 'package:lenco_flutter/src/utils/lenco_phone.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';

/// Requests payments from customers.
///
/// Amounts are in major units: `10.75` means ten kwacha and 75 ngwee.
class LencoCollectionsService {
  /// Creates the service.
  const LencoCollectionsService(this._http, this._encryption);

  final LencoHttpClient _http;
  final LencoEncryptionService _encryption;

  /// Sends a payment prompt to a customer's phone.
  ///
  /// The result is usually `payOffline`: ask the customer to approve on their
  /// phone, then follow the payment with [watchCollection].
  Future<LencoCollection> createMobileMoneyCollection({
    required num amount,
    required String reference,
    required String phone,
    required MobileMoneyOperator operator,
    String country = 'zm',
    LencoFeeBearer? bearer,
  }) async {
    final response = await _http.post(
      'collections/mobile-money',
      body: {
        'amount': RequestValues.amount(amount),
        'reference': RequestValues.reference(reference),
        'phone': LencoPhone.normalize(phone, country: country),
        'operator': operator.value,
        'country': country.toLowerCase(),
        'bearer': bearer?.value,
      },
    );
    return response.object(LencoCollection.fromJson);
  }

  /// Submits the one-time password for a collection that is `otpRequired`.
  ///
  /// This route exists in Lenco's API but is missing from its v2 reference.
  Future<LencoCollection> submitMobileMoneyOtp({
    required String collectionId,
    required String otp,
  }) async {
    final response = await _http.post(
      'collections/mobile-money/submit-otp',
      body: {'id': collectionId, 'otp': otp},
    );
    return response.object(LencoCollection.fromJson);
  }

  /// Charges a card.
  ///
  /// The payment is encrypted with a freshly fetched key, as Lenco requires.
  /// If the result is `threeDsAuthRequired`, open its `authorizationUrl`, then
  /// follow the payment with [watchCollection].
  Future<LencoCollection> createCardCollection(LencoCardPayment payment) async {
    final payload = payment.toJson();
    final key = await _encryption.getEncryptionKey();
    return createEncryptedCardCollection(JweEncryptor(key).encrypt(payload));
  }

  /// Charges a card using a payload that is already encrypted.
  Future<LencoCollection> createEncryptedCardCollection(
    String encryptedPayload,
  ) async {
    final response = await _http.post(
      'collections/card',
      body: {'encryptedPayload': encryptedPayload},
    );
    // Lenco puts the authorization URL next to `data`, not inside it.
    final meta = response.meta;
    return response.object(
      (json) => LencoCollection.fromJson({'meta': ?meta, ...json}),
    );
  }

  /// Lists collections, optionally filtered.
  Future<LencoPage<LencoCollection>> getCollections({
    int? page,
    DateTime? from,
    DateTime? to,
    LencoCollectionStatus? status,
    LencoCollectionType? type,
    String? country,
  }) async {
    final response = await _http.get(
      'collections',
      query: {
        'page': page,
        'from': RequestValues.date(from),
        'to': RequestValues.date(to),
        'status': status?.value,
        'type': type?.value,
        'country': country?.toLowerCase(),
      },
    );
    return response.page(LencoCollection.fromJson);
  }

  /// Gets a collection by Lenco's id.
  Future<LencoCollection> getCollectionById(String id) async {
    final response = await _http.get(
      'collections/${RequestValues.pathSegment(id, 'id')}',
    );
    return response.object(LencoCollection.fromJson);
  }

  /// Gets a collection by your [reference].
  Future<LencoCollection> getCollectionStatus(String reference) async {
    final response = await _http.get(
      'collections/status/${RequestValues.pathSegment(reference, 'reference')}',
    );
    return response.object(LencoCollection.fromJson);
  }

  /// Follows a collection until it succeeds or fails.
  ///
  /// Emits each change. The stream closes after the final status, or after
  /// [timeout] if there is none. Losing the connection does not end it.
  Stream<LencoCollection> watchCollection(
    String reference, {
    Duration interval = const Duration(seconds: 5),
    Duration timeout = const Duration(minutes: 10),
  }) => pollCollection(
    () => getCollectionStatus(reference),
    interval: interval,
    timeout: timeout,
  );
}
