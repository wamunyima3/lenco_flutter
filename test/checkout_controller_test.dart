import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

import 'support/fake_gateway.dart';

const _tick = Duration(seconds: 5);

// testWidgets is used for its fake clock.
void main() {
  group('form', () {
    test('picks the operator from the phone number and normalizes it', () {
      final checkout = fakeCheckout(FakeGateway(), phone: '');
      expect(checkout.canPay, isFalse);
      checkout.phone = '+260 97 111 1111';
      expect(
        checkout.method,
        const LencoMobileMoneyMethod(MobileMoneyOperator.airtel),
      );
      expect(checkout.canPay, isTrue);
      checkout.dispose();
    });

    test('suggests an operator without overriding the choice', () {
      final checkout = fakeCheckout(
        FakeGateway(),
      )..selectMethod(const LencoMobileMoneyMethod(MobileMoneyOperator.airtel));
      expect(checkout.suggestedOperator, MobileMoneyOperator.mtn);
      checkout.dispose();
    });

    test('a card payment only needs what is missing from the payer', () {
      expect(testCard.isComplete(knownPayer), isTrue);
      expect(testCard.isComplete(const LencoPayer()), isFalse);
      // An empty string is not a known value.
      expect(
        const LencoPayer(email: '').missingCardFields,
        contains(LencoCheckoutField.email),
      );
    });

    test('expiry dates last until the end of the month', () {
      final now = DateTime(2026, 12, 31, 23);
      expect(LencoCardInput.parseExpiry('12/26', now: now), isNotNull);
      expect(LencoCardInput.parseExpiry('11/26', now: now), isNull);
      expect(LencoCardInput.parseExpiry('13/27', now: now), isNull);
    });

    test('card details never appear in logs', () {
      expect('$testCard', isNot(contains('4622')));
    });
  });

  group('payment', () {
    testWidgets('follows approval to success', (tester) async {
      final gateway = FakeGateway(status: ['pay-offline', 'successful']);
      final checkout = fakeCheckout(gateway);
      final states = <Type>[];
      checkout.addListener(() => states.add(checkout.state.runtimeType));
      await checkout.pay();
      await tester.pump(_tick);
      expect(states.first, LencoCheckoutSubmitting);
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      expect(gateway.charges, ['ref-1']);
      expect(gateway.phone, '0961111111');
      // A paid checkout cannot be reopened and paid again.
      checkout.edit();
      expect(checkout.canPay, isFalse);
      checkout.dispose();
    });

    testWidgets('a second tap does not send a second payment', (tester) async {
      final gateway = FakeGateway(status: ['successful']);
      final checkout = fakeCheckout(gateway);
      await Future.wait([checkout.pay(), checkout.pay()]);
      await tester.pump(_tick);
      expect(gateway.charges, hasLength(1));
      checkout.dispose();
    });

    testWidgets('a confirmed failure gets a new reference', (tester) async {
      final gateway = FakeGateway(pay: ['failed'], reason: 'Wrong PIN');
      final checkout = fakeCheckout(gateway);
      await checkout.pay();
      expect(checkout.state, isA<LencoCheckoutFailed>());
      checkout.edit();
      await checkout.pay();
      expect(gateway.charges, ['ref-1', 'ref-2']);
      checkout.dispose();
    });

    testWidgets('a lost connection is looked up, not charged again', (
      tester,
    ) async {
      final gateway = FakeGateway(
        pay: [lostConnection],
        status: [const LencoNotFoundException('not yet'), 'successful'],
      );
      final checkout = fakeCheckout(gateway);
      await checkout.pay();
      expect(checkout.state, isA<LencoCheckoutWaiting>());
      await tester.pump();
      await tester.pump(_tick);
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      expect(gateway.charges, ['ref-1']);
      checkout.dispose();
    });

    testWidgets('an unconfirmed payment keeps its reference', (tester) async {
      final gateway = FakeGateway(
        pay: [
          lostConnection,
          const LencoRateLimitException('slow down'),
          duplicate,
        ],
        status: [const LencoNotFoundException('unknown')],
      );
      final checkout = fakeCheckout(gateway);
      await checkout.pay();
      for (var i = 0; i < 6; i++) {
        await tester.pump(_tick);
      }
      expect(checkout.state, isA<LencoCheckoutUnconfirmed>());

      // The repeat is rejected, but the first attempt could still go through.
      checkout.edit();
      await checkout.pay();
      expect(checkout.state, isA<LencoCheckoutEditing>());

      // Lenco knows the reference after all, so follow that payment.
      gateway.status = ['successful'];
      await checkout.pay();
      await tester.pump();
      expect(gateway.charges, ['ref-1', 'ref-1', 'ref-1']);
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      checkout.dispose();
    });

    testWidgets('resumes a payment after a restart', (tester) async {
      final gateway = FakeGateway(status: ['successful']);
      final checkout = fakeCheckout(gateway)..resume('ref-old');
      await tester.pump();
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      expect(gateway.charges, isEmpty);
      checkout.dispose();
    });

    testWidgets('unexpected gateway errors never leave it stuck', (
      tester,
    ) async {
      const crash = FormatException('bug in the app backend');
      final gateway = FakeGateway(pay: [crash], status: [crash]);
      final checkout = fakeCheckout(gateway);
      await checkout.pay();
      await tester.pump();
      expect(checkout.state, isA<LencoCheckoutUnconfirmed>());

      gateway
        ..status = ['otp-required']
        ..otp = [crash];
      checkout.checkAgain();
      await tester.pump();
      gateway.status = ['successful'];
      await checkout.submitOtp('123');
      await tester.pump();
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      expect(gateway.charges, ['ref-1']);
      checkout.dispose();
    });

    testWidgets('resume cannot interrupt a payment being sent', (tester) async {
      final gateway = FakeGateway(status: ['successful']);
      final checkout = fakeCheckout(gateway);
      final payment = checkout.pay();
      checkout.resume('ref-old');
      expect((checkout.state as LencoCheckoutSubmitting).reference, 'ref-1');
      await payment;
      await tester.pump();
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      checkout.dispose();
    });

    testWidgets('dispose stops the checks', (tester) async {
      final gateway = FakeGateway();
      final checkout = fakeCheckout(gateway);
      await checkout.pay();
      await tester.pump();
      checkout.dispose();
      final before = gateway.checks;
      await tester.pump(const Duration(minutes: 1));
      expect(gateway.checks, before);
    });
  });

  group('one-time password', () {
    testWidgets('a wrong one can be corrected', (tester) async {
      final gateway = FakeGateway(
        pay: ['otp-required'],
        status: ['otp-required'],
        otp: [const LencoValidationException('Wrong code'), 'successful'],
      );
      final checkout = fakeCheckout(gateway);
      await checkout.pay();
      await tester.pump();
      await checkout.submitOtp('111');
      final waiting = checkout.state as LencoCheckoutWaiting;
      expect(waiting.error?.message, 'Wrong code');
      expect(waiting.needsOtp, isTrue);
      await checkout.submitOtp(' 222 ');
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      expect(gateway.otps, ['111', '222']);
      // Status checks that still say `otp-required` must not undo the result.
      await tester.pump(_tick);
      expect(checkout.state, isA<LencoCheckoutSucceeded>());
      checkout.dispose();
    });
  });

  group('card', () {
    testWidgets('keeps the bank page after a timeout, and forgets the card', (
      tester,
    ) async {
      final gateway = FakeGateway(
        pay: ['3ds-auth-required'],
        status: ['3ds-auth-required'],
        type: 'card',
        meta: {
          'authorization': {'redirect': 'https://bank.example/3ds'},
        },
      );
      final checkout = fakeCheckout(
        gateway,
        methods: const [LencoCardMethod()],
        payer: knownPayer,
      )..card = testCard;
      await checkout.pay();
      expect(gateway.card?.card.expiryYear, 2099);
      expect(checkout.card.number, isEmpty);
      expect(checkout.card.cvv, isEmpty);
      for (var i = 0; i < 6; i++) {
        await tester.pump(_tick);
      }
      expect(checkout.state, isA<LencoCheckoutUnconfirmed>());
      checkout.checkAgain();
      await tester.pump();
      expect(
        (checkout.state as LencoCheckoutWaiting).authorizationUrl,
        Uri.parse('https://bank.example/3ds'),
      );
      checkout.dispose();
    });
  });
}
