import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/src/ui/checkout_builders.dart';
import 'package:lenco_flutter/src/ui/checkout_controller.dart';
import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_state.dart';
import 'package:lenco_flutter/src/ui/checkout_strings.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';
import 'package:lenco_flutter/src/ui/parts/checkout_form.dart';
import 'package:lenco_flutter/src/ui/parts/checkout_status.dart';
import 'package:lenco_flutter/src/ui/payment_method.dart';

/// A complete checkout, from choosing a method to the result.
///
/// Place it in a page, dialog or bottom sheet. You own the [controller], so
/// dispose it when you are done.
class LencoCheckout extends StatefulWidget {
  /// Creates a checkout.
  const LencoCheckout({
    required this.controller,
    this.onSucceeded,
    this.onDone,
    this.onAuthorize,
    this.strings = const LencoCheckoutStrings(),
    this.builders = const LencoCheckoutBuilders(),
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  /// Runs the checkout.
  final LencoCheckoutController controller;

  /// Called once when the payment succeeds.
  ///
  /// Confirm the payment on your server before you deliver anything.
  final void Function(LencoCollection collection)? onSucceeded;

  /// Leaves the checkout. Adds a button to the success message.
  final VoidCallback? onDone;

  /// Opens the page where the customer authorizes a card payment, for example
  /// with `url_launcher`. Required if cards are accepted.
  final void Function(Uri url)? onAuthorize;

  /// Text shown to the customer.
  final LencoCheckoutStrings strings;

  /// Overrides for individual parts.
  final LencoCheckoutBuilders builders;

  /// Space around the checkout.
  final EdgeInsetsGeometry padding;

  @override
  State<LencoCheckout> createState() => _LencoCheckoutState();
}

class _LencoCheckoutState extends State<LencoCheckout> {
  late final AppLifecycleListener _lifecycle;
  late LencoCheckoutState _last = widget.controller.state;

  @override
  void initState() {
    super.initState();
    _checkCardSupport();
    widget.controller.addListener(_onChange);
    // Customers often leave the app to approve. Timers pause meanwhile, so
    // check as soon as they come back.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (widget.controller.state is LencoCheckoutWaiting) {
          widget.controller.checkAgain();
        }
      },
    );
  }

  @override
  void didUpdateWidget(LencoCheckout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    _checkCardSupport();
    oldWidget.controller.removeListener(_onChange);
    widget.controller.addListener(_onChange);
    _last = widget.controller.state;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _lifecycle.dispose();
    super.dispose();
  }

  void _checkCardSupport() {
    assert(
      widget.onAuthorize != null ||
          !widget.controller.methods.contains(const LencoCardMethod()),
      'Card payments need onAuthorize, to open the bank page.',
    );
  }

  void _onChange() {
    final state = widget.controller.state;
    if (state == _last) return;
    _last = state;
    if (state is LencoCheckoutSucceeded) {
      widget.onSucceeded?.call(state.collection);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LencoCheckoutScope(
      controller: widget.controller,
      strings: widget.strings,
      builders: widget.builders,
      onAuthorize: widget.onAuthorize,
      child: _MaterialHost(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: widget.padding,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: LencoCheckoutTheme.of(context).maxWidth,
                ),
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (context, _) => switch (widget.controller.state) {
                    LencoCheckoutEditing() ||
                    LencoCheckoutSubmitting() => const LencoCheckoutForm(),
                    _ => LencoCheckoutStatus(onDone: widget.onDone),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Supplies what Material widgets need when the app does not.
///
/// Apps built on `package:material_ui`, Cupertino or plain widgets have no
/// `Material`, `Theme` or `MaterialLocalizations` that this library can see.
class _MaterialHost extends StatelessWidget {
  const _MaterialHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasTheme = context.findAncestorWidgetOfExactType<Theme>() != null;
    final hasText =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) !=
        null;
    final host = Material(
      // Without the app's theme, paint a background that suits our text.
      type: hasTheme ? MaterialType.transparency : MaterialType.canvas,
      child: child,
    );
    return hasText
        ? host
        : Localizations.override(
            context: context,
            delegates: const [DefaultMaterialLocalizations.delegate],
            child: host,
          );
  }
}
