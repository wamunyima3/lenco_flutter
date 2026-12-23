import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:meta/meta.dart';

/// A way to pay.
@immutable
sealed class LencoPaymentMethod {
  const LencoPaymentMethod();

  /// Mobile money methods available in [country].
  static List<LencoPaymentMethod> mobileMoney({String country = 'zm'}) => [
    for (final network in switch (country.toLowerCase()) {
      'zm' => const [
        MobileMoneyOperator.mtn,
        MobileMoneyOperator.airtel,
        MobileMoneyOperator.zamtel,
      ],
      'mw' => const [MobileMoneyOperator.airtel, MobileMoneyOperator.tnm],
      _ => const <MobileMoneyOperator>[],
    })
      LencoMobileMoneyMethod(network),
  ];
}

/// Pay from a mobile money account.
class LencoMobileMoneyMethod extends LencoPaymentMethod {
  /// Creates the method.
  const LencoMobileMoneyMethod(this.network);

  /// The mobile money operator.
  final MobileMoneyOperator network;

  @override
  bool operator ==(Object other) =>
      other is LencoMobileMoneyMethod && other.network == network;

  @override
  int get hashCode => network.hashCode;
}

/// Pay with a debit or credit card.
class LencoCardMethod extends LencoPaymentMethod {
  /// Creates the method.
  const LencoCardMethod();

  @override
  bool operator ==(Object other) => other is LencoCardMethod;

  @override
  int get hashCode => (LencoCardMethod).hashCode;
}
