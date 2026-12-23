import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_state.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';

/// Starts the payment. Disabled until the form is complete.
class LencoPayButton extends StatelessWidget {
  /// Creates the button.
  const LencoPayButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final controller = scope.controller;
    final strings = scope.strings;
    final isSending = controller.state is LencoCheckoutSubmitting;
    final child = FilledButton(
      style: LencoCheckoutTheme.of(context).primaryButtonStyle,
      onPressed: controller.canPay ? controller.pay : null,
      child: Text(
        isSending
            ? strings.sending
            : strings.payButton(
                strings.formatAmount(controller.amount, controller.currency),
              ),
      ),
    );
    return scope.builders.payButton?.call(context, controller, child) ?? child;
  }
}
