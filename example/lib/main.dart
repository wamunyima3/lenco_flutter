// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

/// Pass a sandbox key to use Lenco's sandbox:
///
///     flutter run --dart-define=LENCO_SANDBOX_KEY=...
///
/// Without one, payments are simulated. Never ship a live key in an app. Use
/// `LencoClient.proxy` with your own backend instead.
const _sandboxKey = String.fromEnvironment('LENCO_SANDBOX_KEY');

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    const input = InputDecorationTheme(border: OutlineInputBorder());
    return MaterialApp(
      title: 'Lenco example',
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        inputDecorationTheme: input,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
        inputDecorationTheme: input,
      ),
      home: const CheckoutPage(),
    );
  }
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _lenco = _sandboxKey.isEmpty
      ? null
      : LencoClient.sandbox(apiKey: _sandboxKey);
  late LencoCheckoutController _checkout = _newCheckout();

  LencoCheckoutController _newCheckout() => LencoCheckoutController(
    gateway: _lenco == null ? SimulatedGateway() : LencoClientGateway(_lenco),
    amount: 50,
    pollInterval: const Duration(seconds: 2),
  );

  void _startOver() {
    final finished = _checkout;
    setState(() => _checkout = _newCheckout());
    finished.dispose();
  }

  @override
  void dispose() {
    _checkout.dispose();
    _lenco?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: LencoCheckout(
        controller: _checkout,
        onSucceeded: (payment) => debugPrint('Paid ${payment.reference}'),
        onDone: _startOver,
      ),
    );
  }
}

/// Pretends to be Lenco. Numbers ending in 2222222 fail and others succeed.
///
/// It also shows how to connect the checkout to your own backend.
class SimulatedGateway implements LencoCheckoutGateway {
  final _payments = <String, Map<String, dynamic>>{};

  @override
  Future<LencoCollection> payWithMobileMoney({
    required num amount,
    required String currency,
    required String reference,
    required String phone,
    required MobileMoneyOperator operator,
    required String country,
  }) async {
    final isDeclined = phone.endsWith('2222222');
    final payment = {
      'id': reference,
      'initiatedAt': DateTime.now().toUtc().toIso8601String(),
      'amount': '$amount',
      'currency': currency,
      'reference': reference,
      'type': 'mobile-money',
      'status': 'pay-offline',
    };
    _payments[reference] = {
      ...payment,
      'status': isDeclined ? 'failed' : 'successful',
      if (isDeclined) 'reasonForFailure': 'Not enough funds',
    };
    await Future<void>.delayed(const Duration(seconds: 1));
    return LencoCollection.fromJson(payment);
  }

  @override
  Future<LencoCollection> getStatus(String reference) async {
    // The customer needs a moment to enter their PIN.
    await Future<void>.delayed(const Duration(seconds: 3));
    return LencoCollection.fromJson(_payments[reference]!);
  }

  @override
  Future<LencoCollection> payWithCard(LencoCardPayment payment) =>
      throw UnsupportedError('The simulation has no cards');

  @override
  Future<LencoCollection> submitOtp({
    required String collectionId,
    required String otp,
  }) => throw UnsupportedError('The simulation has no one-time passwords');
}
