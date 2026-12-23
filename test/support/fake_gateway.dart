import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

import 'recording_client.dart';

/// Answers a checkout from scripts. Each entry is a status or an exception,
/// and the last one repeats.
class FakeGateway implements LencoCheckoutGateway {
  FakeGateway({
    this.pay = const ['pay-offline'],
    this.status = const ['pay-offline'],
    this.otp = const ['pay-offline'],
    this.type = 'mobile-money',
    this.meta,
    this.reason,
  });

  List<Object> pay;
  List<Object> status;
  List<Object> otp;
  final String type;
  final Map<String, Object?>? meta;
  final String? reason;

  /// References of the payments sent, in order.
  final List<String> charges = [];
  final List<String> otps = [];
  int checks = 0;
  String? phone;
  LencoCardPayment? card;

  Future<LencoCollection> _next(
    List<Object> script,
    int index,
    String reference, {
    bool withMeta = false,
  }) async {
    final next = script[index < script.length ? index : script.length - 1];
    if (next is Exception) throw next;
    return LencoCollection.fromJson({
      ...collectionJson(
        status: next as String,
        reference: reference,
        reasonForFailure: reason,
      ),
      'type': type,
      if (withMeta) 'meta': ?meta,
    });
  }

  @override
  Future<LencoCollection> payWithMobileMoney({
    required num amount,
    required String currency,
    required String reference,
    required String phone,
    required MobileMoneyOperator operator,
    required String country,
  }) {
    this.phone = phone;
    charges.add(reference);
    return _next(pay, charges.length - 1, reference);
  }

  @override
  Future<LencoCollection> payWithCard(LencoCardPayment payment) {
    card = payment;
    charges.add(payment.reference);
    return _next(pay, charges.length - 1, payment.reference, withMeta: true);
  }

  @override
  Future<LencoCollection> getStatus(String reference) =>
      _next(status, checks++, reference);

  @override
  Future<LencoCollection> submitOtp({
    required String collectionId,
    required String otp,
  }) {
    otps.add(otp);
    return _next(this.otp, otps.length - 1, charges.last);
  }
}

/// A checkout with predictable references `ref-1`, `ref-2` and so on.
LencoCheckoutController fakeCheckout(
  LencoCheckoutGateway gateway, {
  String phone = '0961111111',
  List<LencoPaymentMethod>? methods,
  LencoPayer payer = const LencoPayer(),
}) {
  var count = 0;
  return LencoCheckoutController(
    gateway: gateway,
    amount: 1250,
    phone: phone,
    methods: methods,
    payer: payer,
    createReference: () => 'ref-${++count}',
    pollTimeout: const Duration(seconds: 20),
  );
}

const lostConnection = LencoNetworkException('lost', isOutcomeUnknown: true);
const duplicate = LencoValidationException('Duplicate', errorCode: '04');

/// A valid test card that never expires in the lifetime of these tests.
const testCard = LencoCardInput(
  number: '4622 9431 2701 3705',
  expiry: '12/99',
  cvv: '838',
);

const knownPayer = LencoPayer(
  email: 'a@example.com',
  firstName: 'Ada',
  lastName: 'Phiri',
  billing: LencoBillingAddress(
    streetAddress: '1 Road',
    city: 'Lusaka',
    postalCode: '10101',
    country: 'ZM',
  ),
);
