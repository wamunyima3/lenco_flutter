import 'package:flutter/widgets.dart';
import 'package:lenco_flutter/src/ui/card_input.dart';
import 'package:lenco_flutter/src/ui/checkout_controller.dart';
import 'package:lenco_flutter/src/ui/payment_method.dart';

/// Replaces or wraps one part of the checkout.
///
/// Return [child] to keep the default, wrap it, or return something else.
typedef LencoPartBuilder =
    Widget Function(
      BuildContext context,
      LencoCheckoutController controller,
      Widget child,
    );

/// Replaces or wraps something shown once per payment method.
typedef LencoMethodBuilder =
    Widget Function(
      BuildContext context,
      LencoPaymentMethod method,
      bool isSelected,
      Widget child,
    );

/// Replaces or wraps one text field.
typedef LencoFieldBuilder =
    Widget Function(
      BuildContext context,
      LencoCheckoutField field,
      Widget child,
    );

/// Overrides for each part of the checkout. Anything left null looks as usual.
@immutable
class LencoCheckoutBuilders {
  /// Creates the overrides.
  const LencoCheckoutBuilders({
    this.amount,
    this.methodPicker,
    this.methodTile,
    this.methodIcon,
    this.textField,
    this.cardForm,
    this.error,
    this.payButton,
    this.waiting,
    this.otpForm,
    this.unconfirmed,
    this.succeeded,
    this.failed,
  });

  /// The amount to pay.
  final LencoPartBuilder? amount;

  /// The list of payment methods.
  final LencoPartBuilder? methodPicker;

  /// One payment method in the list.
  final LencoMethodBuilder? methodTile;

  /// The icon of a payment method. Use this to show operator logos.
  final LencoMethodBuilder? methodIcon;

  /// Any text field.
  final LencoFieldBuilder? textField;

  /// The group of card fields.
  final LencoPartBuilder? cardForm;

  /// The message shown when a payment is rejected.
  final LencoPartBuilder? error;

  /// The button that starts the payment.
  final LencoPartBuilder? payButton;

  /// Shown while the customer approves the payment.
  final LencoPartBuilder? waiting;

  /// Shown when the operator asks for a one-time password.
  final LencoPartBuilder? otpForm;

  /// Shown when checking stopped before the result was known.
  final LencoPartBuilder? unconfirmed;

  /// Shown after a successful payment.
  final LencoPartBuilder? succeeded;

  /// Shown after a failed payment.
  final LencoPartBuilder? failed;
}
