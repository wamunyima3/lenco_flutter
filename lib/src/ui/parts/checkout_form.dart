import 'package:lenco_flutter/src/ui/card_input.dart';
import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_state.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';
import 'package:lenco_flutter/src/ui/parts/amount_summary.dart';
import 'package:lenco_flutter/src/ui/parts/checkout_error.dart';
import 'package:lenco_flutter/src/ui/parts/checkout_text_field.dart';
import 'package:lenco_flutter/src/ui/parts/method_picker.dart';
import 'package:lenco_flutter/src/ui/parts/pay_button.dart';
import 'package:lenco_flutter/src/ui/payment_method.dart';

/// Everything the customer fills in before paying.
class LencoCheckoutForm extends StatelessWidget {
  /// Creates the form.
  const LencoCheckoutForm({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = LencoCheckoutScope.of(context).controller;
    final hasError = switch (controller.state) {
      LencoCheckoutEditing(:final error) => error != null,
      _ => false,
    };
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: LencoCheckoutTheme.of(context).gap,
        children: [
          const LencoAmountSummary(),
          if (controller.methods.length > 1) const LencoMethodPicker(),
          ...switch (controller.method) {
            LencoMobileMoneyMethod() => const [
              LencoCheckoutTextField(LencoCheckoutField.phone),
              LencoOperatorSuggestion(),
            ],
            LencoCardMethod() => const [LencoCardForm()],
            null => const <Widget>[],
          },
          if (hasError) const LencoCheckoutError(),
          const LencoPayButton(),
        ],
      ),
    );
  }
}

/// Offers to switch operator when the phone number belongs to another one.
class LencoOperatorSuggestion extends StatelessWidget {
  /// Creates the suggestion.
  const LencoOperatorSuggestion({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final controller = scope.controller;
    final suggested = controller.suggestedOperator;
    final method = suggested == null ? null : LencoMobileMoneyMethod(suggested);
    if (suggested == null || !controller.methods.contains(method)) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        style: LencoCheckoutTheme.of(context).secondaryButtonStyle,
        onPressed: controller.isEditing
            ? () => controller.selectMethod(method!)
            : null,
        child: Text(scope.strings.useOperator(suggested)),
      ),
    );
  }
}

/// The card fields the payer has not already provided.
class LencoCardForm extends StatelessWidget {
  /// Creates the form.
  const LencoCardForm({super.key});

  /// Short fields that share a line.
  static const _pairs = {
    LencoCheckoutField.cardExpiry: LencoCheckoutField.cardCvv,
    LencoCheckoutField.firstName: LencoCheckoutField.lastName,
    LencoCheckoutField.postalCode: LencoCheckoutField.country,
  };

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final gap = LencoCheckoutTheme.of(context).gap;
    final fields = scope.controller.payer.missingCardFields;
    final rows = <Widget>[];
    for (var i = 0; i < fields.length; i++) {
      final field = LencoCheckoutTextField(fields[i], key: ValueKey(fields[i]));
      final hasPair =
          i + 1 < fields.length && _pairs[fields[i]] == fields[i + 1];
      if (!hasPair) {
        rows.add(field);
        continue;
      }
      i++;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            Expanded(child: field),
            Expanded(
              child: LencoCheckoutTextField(
                fields[i],
                key: ValueKey(fields[i]),
              ),
            ),
          ],
        ),
      );
    }
    final child = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: rows,
    );
    return scope.builders.cardForm?.call(context, scope.controller, child) ??
        child;
  }
}
