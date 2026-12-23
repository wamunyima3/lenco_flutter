import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';

/// Shows how much the customer will pay.
class LencoAmountSummary extends StatelessWidget {
  /// Creates the summary.
  const LencoAmountSummary({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final theme = LencoCheckoutTheme.of(context);
    final controller = scope.controller;
    final child = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(scope.strings.amountLabel, style: theme.labelStyle),
          Text(
            scope.strings.formatAmount(controller.amount, controller.currency),
            style: theme.amountStyle,
          ),
        ],
      ),
    );
    return scope.builders.amount?.call(context, controller, child) ?? child;
  }
}
