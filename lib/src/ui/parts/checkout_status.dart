import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/src/ui/checkout_builders.dart';
import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_state.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';
import 'package:lenco_flutter/src/ui/parts/otp_form.dart';

/// Tells the customer what is happening after the payment was sent.
///
/// Empty while the form is being filled in.
class LencoCheckoutStatus extends StatelessWidget {
  /// Creates the status.
  const LencoCheckoutStatus({this.onDone, super.key});

  /// Leaves the checkout. Adds a button to the success message.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final theme = LencoCheckoutTheme.of(context);
    final strings = scope.strings;
    final controller = scope.controller;
    final (
      LencoPartBuilder? builder,
      Widget child,
    ) = switch (controller.state) {
      LencoCheckoutEditing() ||
      LencoCheckoutSubmitting() => (null, const SizedBox.shrink()),
      final LencoCheckoutWaiting state => (
        scope.builders.waiting,
        _waiting(scope, state),
      ),
      LencoCheckoutUnconfirmed(:final reference, :final collection) => (
        scope.builders.unconfirmed,
        LencoStatusMessage(
          icon: Icons.schedule,
          title: strings.unconfirmedTitle,
          message: strings.unconfirmedMessage,
          reference: reference,
          action: (strings.checkAgainButton, controller.checkAgain),
          // Lenco may never have received it. Retrying is safe, because the
          // controller reuses the reference.
          secondaryAction: collection == null
              ? (strings.tryAgainButton, controller.edit)
              : null,
        ),
      ),
      LencoCheckoutSucceeded(:final collection) => (
        scope.builders.succeeded,
        LencoStatusMessage(
          icon: Icons.check_circle_outline,
          iconColor: theme.success,
          title: strings.succeededTitle,
          message: strings.formatAmount(controller.amount, controller.currency),
          reference: collection.reference,
          action: onDone == null ? null : (strings.doneButton, onDone!),
        ),
      ),
      LencoCheckoutFailed(:final collection) => (
        scope.builders.failed,
        LencoStatusMessage(
          icon: Icons.error_outline,
          iconColor: theme.error,
          title: strings.failedTitle,
          message: collection.reasonForFailure ?? strings.failedMessage,
          action: (strings.tryAgainButton, controller.edit),
        ),
      ),
    };
    return builder?.call(context, controller, child) ?? child;
  }

  Widget _waiting(LencoCheckoutScope scope, LencoCheckoutWaiting state) {
    final strings = scope.strings;
    final url = state.authorizationUrl;
    final onAuthorize = scope.onAuthorize;
    return LencoStatusMessage(
      icon: Icons.schedule,
      title: strings.waitingTitle,
      message: state.needsOtp
          ? null
          : url != null
          ? strings.authorizeMessage
          : switch (state.collection?.type) {
              LencoCollectionType.mobileMoney => strings.waitingForPhone,
              LencoCollectionType.card => strings.waitingForCard,
              _ => strings.waitingForResult,
            },
      reference: state.reference,
      action: url != null && onAuthorize != null
          ? (strings.authorizeButton, () => onAuthorize(url))
          : null,
      child: state.needsOtp ? const LencoOtpForm() : null,
    );
  }
}

/// An icon, a title, a message and what to do next.
class LencoStatusMessage extends StatelessWidget {
  /// Creates the message.
  const LencoStatusMessage({
    required this.icon,
    required this.title,
    this.iconColor,
    this.message,
    this.reference,
    this.child,
    this.action,
    this.secondaryAction,
    super.key,
  });

  /// Icon above the title.
  final IconData icon;

  /// Colour of [icon]. Defaults to the text colour.
  final Color? iconColor;

  /// What happened.
  final String title;

  /// More detail.
  final String? message;

  /// Payment reference the customer can quote.
  final String? reference;

  /// Extra content below the message.
  final Widget? child;

  /// Label and action of the main button.
  final (String, VoidCallback)? action;

  /// Label and action of a less prominent button.
  final (String, VoidCallback)? secondaryAction;

  @override
  Widget build(BuildContext context) {
    final theme = LencoCheckoutTheme.of(context);
    final strings = LencoCheckoutScope.of(context).strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: theme.gap,
      children: [
        Icon(
          icon,
          size: theme.iconSize * 2,
          color: iconColor ?? theme.bodyStyle.color,
        ),
        Semantics(
          liveRegion: true,
          child: Column(
            spacing: theme.gap / 2,
            children: [
              Text(title, style: theme.titleStyle, textAlign: TextAlign.center),
              if (message case final message?)
                Text(
                  message,
                  style: theme.bodyStyle,
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
        ?child,
        if (reference case final reference?)
          SelectableText(
            '${strings.referenceLabel}: $reference',
            style: theme.labelStyle,
            textAlign: TextAlign.center,
          ),
        if (action case (final label, final onPressed)?)
          FilledButton(
            style: theme.primaryButtonStyle,
            onPressed: onPressed,
            child: Text(label),
          ),
        if (secondaryAction case (final label, final onPressed)?)
          TextButton(
            style: theme.secondaryButtonStyle,
            onPressed: onPressed,
            child: Text(label),
          ),
      ],
    );
  }
}
