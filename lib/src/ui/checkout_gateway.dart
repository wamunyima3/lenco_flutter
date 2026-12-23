import 'package:lenco_flutter/lenco_flutter.dart';

/// What the checkout needs from the outside world.
///
/// Implement this to send payments through your own backend. If your backend
/// forwards Lenco's routes unchanged, use [LencoClientGateway] with
/// [LencoClient.proxy] instead.
abstract interface class LencoCheckoutGateway {
  /// Requests a mobile money payment.
  Future<LencoCollection> payWithMobileMoney({
    required num amount,
    required String currency,
    required String reference,
    required String phone,
    required MobileMoneyOperator operator,
    required String country,
  });

  /// Charges a card.
  Future<LencoCollection> payWithCard(LencoCardPayment payment);

  /// Submits the one-time password for a payment that is `otpRequired`.
  Future<LencoCollection> submitOtp({
    required String collectionId,
    required String otp,
  });

  /// Gets the current state of the payment with [reference].
  Future<LencoCollection> getStatus(String reference);
}

/// Sends checkout payments through a [LencoClient].
class LencoClientGateway implements LencoCheckoutGateway {
  /// Creates a gateway. [bearer] decides who pays Lenco's fee.
  const LencoClientGateway(this.client, {this.bearer});

  /// The client that sends the requests.
  final LencoClient client;

  /// Who pays the fee for mobile money. Defaults to your Lenco setting.
  final LencoFeeBearer? bearer;

  /// Lenco derives the currency from [country], so [currency] is not sent.
  @override
  Future<LencoCollection> payWithMobileMoney({
    required num amount,
    required String currency,
    required String reference,
    required String phone,
    required MobileMoneyOperator operator,
    required String country,
  }) => client.collections.createMobileMoneyCollection(
    amount: amount,
    reference: reference,
    phone: phone,
    operator: operator,
    country: country,
    bearer: bearer,
  );

  @override
  Future<LencoCollection> payWithCard(LencoCardPayment payment) =>
      client.collections.createCardCollection(payment);

  @override
  Future<LencoCollection> submitOtp({
    required String collectionId,
    required String otp,
  }) => client.collections.submitMobileMoneyOtp(
    collectionId: collectionId,
    otp: otp,
  );

  @override
  Future<LencoCollection> getStatus(String reference) =>
      client.collections.getCollectionStatus(reference);
}
