import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_state.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';

/// Explains why the last attempt was rejected. Empty when nothing is wrong.
class LencoCheckoutError extends StatelessWidget {
  /// Creates the message.
  const LencoCheckoutError({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final theme = LencoCheckoutTheme.of(context);
    final error = switch (scope.controller.state) {
      LencoCheckoutEditing(:final error) => error,
      LencoCheckoutWaiting(:final error) => error,
      _ => null,
    };
    if (error == null) return const SizedBox.shrink();
    final child = Semantics(
      liveRegion: true,
      child: Text(
        scope.strings.describeError(error),
        style: theme.bodyStyle.copyWith(color: theme.error),
      ),
    );
    return scope.builders.error?.call(context, scope.controller, child) ??
        child;
  }
}
