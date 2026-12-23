import 'package:flutter/widgets.dart';
import 'package:lenco_flutter/src/ui/checkout_builders.dart';
import 'package:lenco_flutter/src/ui/checkout_controller.dart';
import 'package:lenco_flutter/src/ui/checkout_strings.dart';

/// Gives the checkout parts below it their controller, text and overrides.
///
/// `LencoCheckout` adds one for you. Add it yourself to arrange the parts in
/// your own layout.
class LencoCheckoutScope extends InheritedNotifier<LencoCheckoutController> {
  /// Creates a scope.
  const LencoCheckoutScope({
    required this.controller,
    required super.child,
    this.strings = const LencoCheckoutStrings(),
    this.builders = const LencoCheckoutBuilders(),
    this.onAuthorize,
    super.key,
  }) : super(notifier: controller);

  /// Runs the checkout.
  final LencoCheckoutController controller;

  /// Text shown to the customer.
  final LencoCheckoutStrings strings;

  /// Overrides for individual parts.
  final LencoCheckoutBuilders builders;

  /// Opens the page where the customer authorizes a card payment.
  final void Function(Uri url)? onAuthorize;

  /// The closest scope. The caller rebuilds whenever the checkout changes.
  static LencoCheckoutScope of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<LencoCheckoutScope>();
    if (scope == null) {
      throw FlutterError(
        'No LencoCheckoutScope found above ${context.widget.runtimeType}.\n'
        'Put checkout parts inside a LencoCheckout or a LencoCheckoutScope.',
      );
    }
    return scope;
  }

  @override
  bool updateShouldNotify(LencoCheckoutScope oldWidget) =>
      super.updateShouldNotify(oldWidget) ||
      strings != oldWidget.strings ||
      builders != oldWidget.builders ||
      onAuthorize != oldWidget.onAuthorize;
}
