@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

import '../support/fake_gateway.dart';

/// Runs against Lenco's real sandbox. Needs a sandbox key:
///
///     LENCO_SANDBOX_KEY=... flutter test test/e2e/sandbox_test.dart
///
/// It only ever talks to the sandbox host, so no real money can move.
void main() {
  final key = Platform.environment['LENCO_SANDBOX_KEY'] ?? '';

  group('Lenco sandbox', () {
    late LencoClient lenco;
    setUpAll(() => lenco = LencoClient.sandbox(apiKey: key));
    tearDownAll(() => lenco.close());

    Future<LencoCollection> pay(String phone) async {
      final reference = LencoReference.generate('sdk-e2e');
      await lenco.collections.createMobileMoneyCollection(
        amount: 10,
        reference: reference,
        phone: phone,
        operator: MobileMoneyOperator.detect(phone)!,
      );
      return lenco.collections
          .watchCollection(reference, timeout: const Duration(minutes: 2))
          .last;
    }

    test('every list endpoint parses', () async {
      await Future.wait([
        lenco.accounts.getAccounts(),
        lenco.banks.getBanks(),
        lenco.collections.getCollections(),
        lenco.settlements.getSettlements(),
        lenco.transactions.getTransactions(),
        lenco.transferRecipients.getRecipients(),
        lenco.transfers.getTransfers(),
      ]);
    });

    test('approved mobile money succeeds', () async {
      final paid = await pay('0961111111');
      expect(paid.status, LencoCollectionStatus.successful);
    });

    test('declined mobile money fails with a reason', () async {
      final declined = await pay('0962222222');
      expect(declined.status, LencoCollectionStatus.failed);
      expect(declined.reasonForFailure, isNotEmpty);
    });

    test('an encrypted card is accepted', () async {
      final card = await lenco.collections.createCardCollection(
        testCard
            .withField(LencoCheckoutField.cardExpiry, '12/30')
            .toPayment(
              amount: 10,
              currency: 'ZMW',
              reference: LencoReference.generate('sdk-e2e'),
              payer: knownPayer,
            ),
      );
      expect(card.status, isNot(LencoCollectionStatus.unknown));
    });
  }, skip: key.isEmpty ? 'Set LENCO_SANDBOX_KEY to run' : false);
}
