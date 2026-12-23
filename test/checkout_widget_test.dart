// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

import 'support/fake_gateway.dart';

Future<LencoCheckoutController> _show(
  WidgetTester tester,
  FakeGateway gateway, {
  String phone = '',
  List<LencoPaymentMethod>? methods,
  LencoPayer payer = const LencoPayer(),
  LencoCheckoutStrings strings = const LencoCheckoutStrings(),
  LencoCheckoutBuilders builders = const LencoCheckoutBuilders(),
  void Function(LencoCollection)? onSucceeded,
  void Function(Uri)? onAuthorize,
  double textScale = 1,
}) async {
  final checkout = fakeCheckout(
    gateway,
    phone: phone,
    methods: methods,
    payer: payer,
  );
  addTearDown(checkout.dispose);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: LencoCheckout(
          controller: checkout,
          strings: strings,
          builders: builders,
          onSucceeded: onSucceeded,
          onAuthorize: onAuthorize ?? (_) {},
        ),
      ),
    ),
  );
  return checkout;
}

Finder _field(LencoCheckoutField field) => find.byWidgetPredicate(
  (widget) => widget is LencoCheckoutTextField && widget.field == field,
);

const _allMethods = [
  LencoMobileMoneyMethod(MobileMoneyOperator.mtn),
  LencoMobileMoneyMethod(MobileMoneyOperator.airtel),
  LencoCardMethod(),
];

void main() {
  testWidgets('pays with mobile money', (tester) async {
    final gateway = FakeGateway(status: ['pay-offline', 'successful']);
    final results = <LencoCollection>[];
    await _show(tester, gateway, onSucceeded: results.add);
    expect(find.text('ZMW 1,250.00'), findsOneWidget);

    await tester.tap(find.text('MTN MoMo'));
    await tester.pump();
    await tester.enterText(_field(LencoCheckoutField.phone), '0961111111');
    await tester.pump();
    await tester.tap(find.text('Pay ZMW 1,250.00'));
    await tester.pump();
    expect(find.textContaining('mobile money PIN'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Payment successful'), findsOneWidget);
    expect(results, hasLength(1));
  });

  testWidgets('pays with a card, asking only for what is missing', (
    tester,
  ) async {
    final opened = <Uri>[];
    final gateway = FakeGateway(
      pay: ['3ds-auth-required'],
      status: ['3ds-auth-required'],
      type: 'card',
      meta: {
        'authorization': {'redirect': 'https://bank.example/3ds'},
      },
    );
    await _show(
      tester,
      gateway,
      methods: _allMethods,
      payer: knownPayer,
      onAuthorize: opened.add,
    );
    await tester.tap(find.text('Debit or credit card'));
    await tester.pump();
    expect(find.byType(LencoCheckoutTextField), findsNWidgets(3));

    // Pasted text is accepted in any common format.
    await tester.enterText(
      _field(LencoCheckoutField.cardNumber),
      '4622-9431-2701-3705',
    );
    await tester.enterText(_field(LencoCheckoutField.cardExpiry), '1/2099');
    await tester.enterText(_field(LencoCheckoutField.cardCvv), '838');
    await tester.pump();
    expect(find.text('4622 9431 2701 3705'), findsOneWidget);
    expect(find.text('01/99'), findsOneWidget);

    await tester.tap(find.byType(LencoPayButton));
    await tester.pump();
    await tester.tap(find.text('Continue to your bank'));
    expect(opened, [Uri.parse('https://bank.example/3ds')]);
    gateway.status = ['successful'];
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Payment successful'), findsOneWidget);
  });

  testWidgets('shows the reason next to the button when rejected', (
    tester,
  ) async {
    await _show(
      tester,
      FakeGateway(pay: [const LencoValidationException('Amount too low')]),
      phone: '0961111111',
    );
    await tester.tap(find.byType(LencoPayButton));
    await tester.pump();
    expect(find.text('Amount too low'), findsOneWidget);
    expect(find.byType(LencoPayButton), findsOneWidget);
  });

  testWidgets('shows why a payment failed and lets the customer retry', (
    tester,
  ) async {
    await _show(
      tester,
      FakeGateway(pay: ['failed'], reason: 'Not enough funds'),
      phone: '0961111111',
    );
    await tester.tap(find.byType(LencoPayButton));
    await tester.pump();
    expect(find.text('Not enough funds'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('0961111111'), findsOneWidget);
  });

  testWidgets('points out a bad number after leaving the field', (
    tester,
  ) async {
    await _show(tester, FakeGateway(), methods: _allMethods, phone: '096');
    await tester.enterText(_field(LencoCheckoutField.phone), '0961');
    await tester.pump();
    expect(find.text('Enter a full phone number'), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(find.text('Enter a full phone number'), findsOneWidget);
  });

  testWidgets('offers the operator the number belongs to', (tester) async {
    final checkout = await _show(tester, FakeGateway(), phone: '0961111111');
    await tester.tap(find.text('Airtel Money'));
    await tester.pump();
    await tester.tap(find.text('Use MTN MoMo for this number'));
    await tester.pump();
    expect(
      checkout.method,
      const LencoMobileMoneyMethod(MobileMoneyOperator.mtn),
    );
  });

  testWidgets('asks for a one-time password', (tester) async {
    final gateway = FakeGateway(
      pay: ['otp-required'],
      status: ['otp-required'],
      otp: ['successful'],
    );
    await _show(tester, gateway, phone: '0961111111');
    await tester.tap(find.byType(LencoPayButton));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(find.text('Payment successful'), findsOneWidget);
    expect(gateway.otps, ['123456']);
  });

  testWidgets('checks at once when the customer returns to the app', (
    tester,
  ) async {
    final gateway = FakeGateway();
    await _show(tester, gateway, phone: '0961111111');
    await tester.tap(find.byType(LencoPayButton));
    await tester.pump();
    gateway.status = ['successful'];
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();
    expect(find.text('Payment successful'), findsOneWidget);
  });

  group('customization', () {
    testWidgets('every part can be wrapped or replaced', (tester) async {
      final checkout = await _show(
        tester,
        FakeGateway(),
        methods: _allMethods,
        strings: LencoCheckoutStrings(
          methodLabel: 'Lipila na',
          payButton: (amount) => 'Lipila $amount',
        ),
        builders: LencoCheckoutBuilders(
          amount: (_, checkout, _) => Text('total ${checkout.amount}'),
          methodIcon: (_, method, _, child) =>
              method is LencoCardMethod ? const Text('logo') : child,
          textField: (_, field, child) =>
              KeyedSubtree(key: ValueKey('custom ${field.name}'), child: child),
        ),
      );
      checkout.selectMethod(_allMethods.first);
      await tester.pump();
      expect(find.text('total 1250'), findsOneWidget);
      expect(find.text('Lipila na'), findsOneWidget);
      expect(find.text('Lipila ZMW 1,250.00'), findsOneWidget);
      expect(find.text('logo'), findsOneWidget);
      expect(find.byKey(const ValueKey('custom phone')), findsOneWidget);
    });

    testWidgets('parts work alone inside a scope', (tester) async {
      final checkout = fakeCheckout(FakeGateway());
      addTearDown(checkout.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LencoCheckoutScope(
              controller: checkout,
              child: const Column(
                children: [
                  LencoPayButton(),
                  LencoCheckoutTextField(LencoCheckoutField.phone),
                ],
              ),
            ),
          ),
        ),
      );
      checkout.phone = '0961234567';
      await tester.pump();
      expect(find.text('0961234567'), findsOneWidget);
    });

    testWidgets('a part outside a scope explains the fix', (tester) async {
      await tester.pumpWidget(const LencoPayButton());
      expect('${tester.takeException()}', contains('LencoCheckoutScope'));
    });
  });

  testWidgets('works in an app without this Material library', (tester) async {
    // As in apps that use package:material_ui or Cupertino.
    final checkout = fakeCheckout(FakeGateway(status: ['successful']));
    addTearDown(checkout.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: LencoCheckout(controller: checkout),
      ),
    );
    await tester.enterText(_field(LencoCheckoutField.phone), '0961111112');
    await tester.pump();
    await tester.tap(find.byType(LencoPayButton));
    await tester.pump();
    await tester.pump();
    expect(find.text('Payment successful'), findsOneWidget);
  });

  group('accessibility', () {
    testWidgets('tap targets, labels and contrast meet guidelines', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _show(
        tester,
        FakeGateway(),
        methods: _allMethods,
        phone: '0961111111',
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    testWidgets('fits a small phone with very large text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final checkout = await _show(
        tester,
        FakeGateway(),
        methods: _allMethods,
        textScale: 2,
      );
      checkout.selectMethod(const LencoCardMethod());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
