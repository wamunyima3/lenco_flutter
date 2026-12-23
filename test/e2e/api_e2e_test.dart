import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';

import '../support/fake_gateway.dart';
import '../support/fake_lenco_server.dart';

/// Whole payment journeys over real HTTP against a local copy of the sandbox.
void main() {
  late FakeLencoServer server;
  late LencoClient lenco;

  setUp(() async {
    server = await FakeLencoServer.start();
    lenco = server.client();
  });
  tearDown(() async {
    lenco.close();
    await server.stop();
  });

  Future<LencoCollection> collect(String phone, {String reference = 'r-1'}) =>
      lenco.collections.createMobileMoneyCollection(
        amount: 10.75,
        reference: reference,
        phone: phone,
        operator: MobileMoneyOperator.detect(phone)!,
      );

  Future<LencoCollection> finish(String reference) => lenco.collections
      .watchCollection(reference, interval: const Duration(milliseconds: 5))
      .last;

  test('a customer approves a mobile money payment', () async {
    final started = await collect('+260 96 1111111');
    expect(started.status, LencoCollectionStatus.payOffline);
    final paid = await finish('r-1');
    expect(paid.status, LencoCollectionStatus.successful);
    expect(paid.raw['amount'], '10.75');
    expect(paid.mobileMoneyDetails?.phone, '0961111111');
  });

  test('a declined payment says why', () async {
    await collect('0962222222');
    final declined = await finish('r-1');
    expect(declined.status, LencoCollectionStatus.failed);
    expect(declined.reasonForFailure, 'Not enough funds');
  });

  test('a card is encrypted, approved at the bank and paid', () async {
    final started = await lenco.collections.createCardCollection(
      testCard.toPayment(
        amount: 99,
        currency: 'ZMW',
        reference: 'r-1',
        payer: knownPayer,
      ),
    );
    expect(started.status, LencoCollectionStatus.threeDsAuthRequired);
    server.approveCard(started.authorizationUrl!);
    final paid = await finish('r-1');
    expect(paid.status, LencoCollectionStatus.successful);
    expect(paid.cardDetails?.last4, '3705');
  });

  test('a payment whose answer is lost can be found by reference', () async {
    server.dropNextAnswer = true;
    await expectLater(
      collect('0961111111'),
      throwsA(
        isA<LencoNetworkException>().having(
          (e) => e.isOutcomeUnknown,
          'isOutcomeUnknown',
          isTrue,
        ),
      ),
    );
    expect((await finish('r-1')).status, LencoCollectionStatus.successful);
    expect(server.collections, hasLength(1));
  });

  test('a transfer whose answer is lost is sent once', () async {
    server.dropNextAnswer = true;
    await expectLater(
      lenco.transfers.transferToMobileMoney(
        accountId: 'account-1',
        amount: 5,
        reference: 't-1',
        phone: '0961111111',
        operator: MobileMoneyOperator.mtn,
      ),
      throwsA(isA<LencoNetworkException>()),
    );
    final transfer = await lenco.transfers.getTransferStatus('t-1');
    expect(transfer.status, LencoTransferStatus.successful);
    expect(server.transfers, hasLength(1));
  });

  test('lookups recover from a gateway outage', () async {
    await collect('0961111111');
    server.gatewayErrors = 2;
    final found = await lenco.collections.getCollectionStatus('r-1');
    expect(found.reference, 'r-1');
  });

  test('a reused reference and a wrong key are reported clearly', () async {
    await collect('0961111111');
    await expectLater(
      collect('0961111111'),
      throwsA(
        isA<LencoValidationException>().having(
          (e) => e.code,
          'code',
          LencoErrorCode.invalidOrDuplicateReference,
        ),
      ),
    );
    final stranger = server.client(key: 'wrong');
    addTearDown(stranger.close);
    await expectLater(
      stranger.collections.getCollectionStatus('r-1'),
      throwsA(isA<LencoAuthenticationException>()),
    );
  });
}
