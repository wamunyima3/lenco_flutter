import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

import '../support/fake_gateway.dart';
import '../support/fake_lenco_server.dart';

/// The checkout widget, driven by taps, against a real HTTP server.
void main() {
  // Uses the real clock and network, unlike the default test binding.
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  // The binding blocks HTTP by default.
  HttpOverrides.global = null;

  Future<LencoCheckoutController> open(
    WidgetTester tester,
    FakeLencoServer server, {
    void Function(Uri)? onAuthorize,
  }) async {
    final lenco = server.client();
    final checkout = LencoCheckoutController(
      gateway: LencoClientGateway(lenco),
      amount: 25,
      methods: [...LencoPaymentMethod.mobileMoney(), const LencoCardMethod()],
      payer: knownPayer,
      pollInterval: const Duration(milliseconds: 20),
    );
    addTearDown(() async {
      checkout.dispose();
      lenco.close();
      await server.stop();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LencoCheckout(
            controller: checkout,
            onAuthorize: onAuthorize ?? (_) {},
          ),
        ),
      ),
    );
    return checkout;
  }

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(finder, findsOneWidget);
  }

  Finder field(LencoCheckoutField field) => find.byWidgetPredicate(
    (widget) => widget is LencoCheckoutTextField && widget.field == field,
  );

  Future<void> payByPhone(WidgetTester tester, String phone) async {
    await tester.tap(find.text('MTN MoMo'));
    await tester.pump();
    await tester.enterText(field(LencoCheckoutField.phone), phone);
    await tester.pump();
    await tester.tap(find.byType(LencoPayButton));
  }

  testWidgets('mobile money succeeds', (tester) async {
    final server = await FakeLencoServer.start();
    await open(tester, server);
    await payByPhone(tester, '0961111111');
    await waitFor(tester, find.text('Payment successful'));
    expect(server.collections, hasLength(1));
  });

  testWidgets('a declined payment can be retried', (tester) async {
    final server = await FakeLencoServer.start();
    await open(tester, server);
    await payByPhone(tester, '0962222222');
    await waitFor(tester, find.text('Not enough funds'));
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await payByPhone(tester, '0961111111');
    await waitFor(tester, find.text('Payment successful'));
    expect(server.collections, hasLength(2));
  });

  testWidgets('a lost answer still ends in one successful payment', (
    tester,
  ) async {
    final server = await FakeLencoServer.start();
    server.dropNextAnswer = true;
    await open(tester, server);
    await payByPhone(tester, '0961111111');
    await waitFor(tester, find.text('Payment successful'));
    expect(server.collections, hasLength(1));
  });

  testWidgets('a card is approved at the bank', (tester) async {
    final server = await FakeLencoServer.start();
    await open(tester, server, onAuthorize: server.approveCard);
    await tester.tap(find.text('Debit or credit card'));
    await tester.pump();
    for (final (name, text) in [
      (LencoCheckoutField.cardNumber, testCard.number),
      (LencoCheckoutField.cardExpiry, testCard.expiry),
      (LencoCheckoutField.cardCvv, testCard.cvv),
    ]) {
      await tester.enterText(field(name), text);
      await tester.pump();
    }
    await tester.ensureVisible(find.byType(LencoPayButton));
    await tester.pump();
    await tester.tap(find.byType(LencoPayButton));
    await waitFor(tester, find.text('Continue to your bank'));
    await tester.tap(find.text('Continue to your bank'));
    await waitFor(tester, find.text('Payment successful'));
  });

  testWidgets('a one-time password is asked for and checked', (tester) async {
    final server = await FakeLencoServer.start();
    final checkout = await open(tester, server);
    checkout.phone = '0971234567';
    await tester.pump();
    await tester.tap(find.byType(LencoPayButton));
    await waitFor(tester, find.text('Confirm'));
    await tester.enterText(find.byType(TextField), '111111');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await waitFor(tester, find.text('Invalid OTP'));
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await waitFor(tester, find.text('Payment successful'));
  });
}
