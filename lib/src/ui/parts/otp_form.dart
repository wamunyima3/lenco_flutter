import 'package:lenco_flutter/src/ui/checkout_scope.dart';
import 'package:lenco_flutter/src/ui/checkout_theme.dart';
import 'package:lenco_flutter/src/ui/material.dart';
import 'package:lenco_flutter/src/ui/parts/checkout_error.dart';

/// Asks for the one-time password some operators send.
class LencoOtpForm extends StatefulWidget {
  /// Creates the form.
  const LencoOtpForm({super.key});

  @override
  State<LencoOtpForm> createState() => _LencoOtpFormState();
}

class _LencoOtpFormState extends State<LencoOtpForm> {
  final _otp = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSending || _otp.text.trim().isEmpty) return;
    setState(() => _isSending = true);
    await LencoCheckoutScope.of(context).controller.submitOtp(_otp.text);
    if (mounted) setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    final scope = LencoCheckoutScope.of(context);
    final theme = LencoCheckoutTheme.of(context);
    final child = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: theme.gap,
      children: [
        Text(scope.strings.otpMessage, style: theme.bodyStyle),
        TextField(
          controller: _otp,
          enabled: !_isSending,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(labelText: scope.strings.otpLabel),
        ),
        const LencoCheckoutError(),
        ListenableBuilder(
          listenable: _otp,
          builder: (context, _) => FilledButton(
            style: theme.primaryButtonStyle,
            onPressed: _isSending || _otp.text.trim().isEmpty ? null : _submit,
            child: Text(scope.strings.otpButton),
          ),
        ),
      ],
    );
    return scope.builders.otpForm?.call(context, scope.controller, child) ??
        child;
  }
}
