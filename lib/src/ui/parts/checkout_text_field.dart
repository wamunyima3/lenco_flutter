import 'package:flutter/services.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/src/ui/card_input.dart';
import 'package:lenco_flutter/src/ui/checkout_controller.dart';
import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/material.dart';

/// One text field of the checkout, connected to the controller.
///
/// Place these anywhere inside a `LencoCheckoutScope` to lay out your own form.
class LencoCheckoutTextField extends StatefulWidget {
  /// Creates the field for [field].
  const LencoCheckoutTextField(this.field, {this.decoration, super.key});

  /// What the customer types here.
  final LencoCheckoutField field;

  /// Replaces the default label and hint.
  final InputDecoration? decoration;

  @override
  State<LencoCheckoutTextField> createState() => _LencoCheckoutTextFieldState();
}

class _LencoCheckoutTextFieldState extends State<LencoCheckoutTextField> {
  final _text = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LencoCheckoutTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Shows changes made through the controller, without moving the cursor
  /// while the customer types.
  void _sync() {
    final value = _read(LencoCheckoutScope.of(context).controller);
    if (value != _text.text) _text.text = value;
  }

  String _read(LencoCheckoutController controller) =>
      widget.field == LencoCheckoutField.phone
      ? controller.phone
      : controller.card[widget.field];

  void _write(LencoCheckoutController controller, String value) {
    if (widget.field == LencoCheckoutField.phone) {
      controller.phone = value;
    } else {
      controller.card = controller.card.withField(widget.field, value);
    }
  }

  bool _isValid(LencoCheckoutController controller) =>
      widget.field == LencoCheckoutField.phone
      ? LencoPhone.isValid(controller.phone, country: controller.country)
      : controller.card.isValid(widget.field);

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final controller = scope.controller;
    final strings = scope.strings;
    final field = widget.field;
    final traits = _FieldTraits.of(field);
    final child = TextFormField(
      controller: _text,
      enabled: controller.isEditing,
      onChanged: (value) => _write(controller, value),
      // Point out mistakes when the customer moves on, not while typing.
      autovalidateMode: AutovalidateMode.onUnfocus,
      validator: (value) => (value ?? '').isEmpty || _isValid(controller)
          ? null
          : strings.fieldError(field),
      keyboardType: traits.keyboard,
      autofillHints: [traits.autofill],
      textCapitalization: traits.capitalization,
      textInputAction: TextInputAction.next,
      obscureText: field == LencoCheckoutField.cardCvv,
      autocorrect: false,
      enableSuggestions: !traits.isSensitive,
      inputFormatters: traits.formatters,
      decoration:
          widget.decoration ??
          InputDecoration(
            labelText: strings.fieldLabel(field),
            hintText: strings.fieldHint(field),
          ),
    );
    return scope.builders.textField?.call(context, field, child) ?? child;
  }
}

/// How each field behaves on the keyboard.
class _FieldTraits {
  const _FieldTraits(
    this.autofill, {
    this.keyboard = TextInputType.text,
    this.capitalization = TextCapitalization.words,
    this.formatters = const [],
    this.isSensitive = false,
  });

  factory _FieldTraits.of(LencoCheckoutField field) => switch (field) {
    LencoCheckoutField.phone => const _FieldTraits(
      AutofillHints.telephoneNumber,
      keyboard: TextInputType.phone,
    ),
    LencoCheckoutField.cardNumber => const _FieldTraits(
      AutofillHints.creditCardNumber,
      keyboard: TextInputType.number,
      formatters: [_GroupDigits(size: 4, separator: ' ', maxDigits: 19)],
      isSensitive: true,
    ),
    LencoCheckoutField.cardExpiry => const _FieldTraits(
      AutofillHints.creditCardExpirationDate,
      keyboard: TextInputType.number,
      formatters: [_ExpiryFormatter()],
      isSensitive: true,
    ),
    LencoCheckoutField.cardCvv => const _FieldTraits(
      AutofillHints.creditCardSecurityCode,
      keyboard: TextInputType.number,
      formatters: [_GroupDigits(size: 4, separator: '', maxDigits: 4)],
      isSensitive: true,
    ),
    LencoCheckoutField.email => const _FieldTraits(
      AutofillHints.email,
      keyboard: TextInputType.emailAddress,
      capitalization: TextCapitalization.none,
    ),
    LencoCheckoutField.firstName => const _FieldTraits(AutofillHints.givenName),
    LencoCheckoutField.lastName => const _FieldTraits(AutofillHints.familyName),
    LencoCheckoutField.streetAddress => const _FieldTraits(
      AutofillHints.fullStreetAddress,
    ),
    LencoCheckoutField.city => const _FieldTraits(AutofillHints.addressCity),
    LencoCheckoutField.postalCode => const _FieldTraits(
      AutofillHints.postalCode,
    ),
    LencoCheckoutField.country => const _FieldTraits(
      AutofillHints.countryCode,
      capitalization: TextCapitalization.characters,
    ),
  };

  final String autofill;
  final TextInputType keyboard;
  final TextCapitalization capitalization;
  final List<TextInputFormatter> formatters;
  final bool isSensitive;
}

/// Keeps digits only and splits them into groups. Pasted text works too.
class _GroupDigits extends TextInputFormatter {
  const _GroupDigits({
    required this.size,
    required this.separator,
    required this.maxDigits,
  });

  final int size;
  final String separator;
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    // Count digits before the cursor, so editing in the middle keeps it there.
    final cursor = newValue.selection.end.clamp(0, newValue.text.length);
    final before = newValue.text
        .substring(0, cursor)
        .replaceAll(RegExp(r'\D'), '')
        .length
        .clamp(0, digits.length);
    final text = _group(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: _group(digits.substring(0, before)).length,
      ),
    );
  }

  String _group(String digits) {
    final result = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % size == 0) result.write(separator);
      result.write(digits[i]);
    }
    return '$result';
  }
}

/// Formats an expiry date as `MM/YY`, including pasted `MM/YYYY`.
class _ExpiryFormatter extends TextInputFormatter {
  const _ExpiryFormatter();

  static const _digits = _GroupDigits(size: 2, separator: '/', maxDigits: 4);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final long = RegExp(
      r'^\s*(\d{1,2})\s*[/-]\s*(?:20)?(\d{2})\s*$',
    ).firstMatch(newValue.text);
    if (long == null) return _digits.formatEditUpdate(oldValue, newValue);
    final text = '${long[1]!.padLeft(2, '0')}/${long[2]}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
