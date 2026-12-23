import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';
import 'package:lenco_flutter/src/ui/payment_method.dart';

/// Lets the customer choose how to pay. Empty when there is only one way.
class LencoMethodPicker extends StatelessWidget {
  /// Creates the picker.
  const LencoMethodPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final theme = LencoCheckoutTheme.of(context);
    final controller = scope.controller;
    if (controller.methods.length < 2) return const SizedBox.shrink();
    final child = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: theme.gap / 2,
      children: [
        Text(scope.strings.methodLabel, style: theme.labelStyle),
        for (final method in controller.methods) LencoMethodTile(method),
      ],
    );
    return scope.builders.methodPicker?.call(context, controller, child) ??
        child;
  }
}

/// One way to pay.
class LencoMethodTile extends StatelessWidget {
  /// Creates the tile for [method].
  const LencoMethodTile(this.method, {super.key});

  /// The method to choose when tapped.
  final LencoPaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final theme = LencoCheckoutTheme.of(context);
    final controller = scope.controller;
    final isSelected = controller.method == method;
    final color = isSelected ? theme.accent : theme.outline;
    final child = MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: theme.radius,
            onTap: controller.isEditing
                ? () => controller.selectMethod(method)
                : null,
            child: Ink(
              padding: theme.tilePadding,
              decoration: BoxDecoration(
                borderRadius: theme.radius,
                border: Border.all(color: color, width: 2),
              ),
              child: Row(
                spacing: theme.gap,
                children: [
                  LencoMethodIcon(method),
                  Expanded(
                    child: Text(
                      scope.strings.methodName(method),
                      style: theme.bodyStyle,
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: theme.iconSize,
                    color: color,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return scope.builders.methodTile?.call(
          context,
          method,
          isSelected,
          child,
        ) ??
        child;
  }
}

/// The icon of a payment method.
class LencoMethodIcon extends StatelessWidget {
  /// Creates the icon for [method].
  const LencoMethodIcon(this.method, {super.key});

  /// The method to represent.
  final LencoPaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final theme = LencoCheckoutTheme.of(context);
    final child = Icon(
      switch (method) {
        LencoMobileMoneyMethod() => Icons.smartphone,
        LencoCardMethod() => Icons.credit_card,
      },
      size: theme.iconSize,
      color: theme.bodyStyle.color,
    );
    return scope.builders.methodIcon?.call(
          context,
          method,
          scope.controller.method == method,
          child,
        ) ??
        child;
  }
}
