import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/src/ui/card_input.dart';
import 'package:lenco_flutter/src/ui/payment_method.dart';
import 'package:meta/meta.dart';

/// Every word the checkout shows. Override what you need, or translate it all.
@immutable
class LencoCheckoutStrings {
  /// Creates the text. Defaults to English.
  const LencoCheckoutStrings({
    this.amountLabel = 'Amount to pay',
    this.methodLabel = 'Pay with',
    this.cardMethod = 'Debit or credit card',
    this.sending = 'Sending payment',
    this.waitingTitle = 'Approve the payment',
    this.waitingForPhone =
        'Enter your mobile money PIN when the prompt appears on your phone.',
    this.waitingForCard = 'We are waiting for your bank to confirm.',
    this.waitingForResult = 'We are checking the payment.',
    this.authorizeMessage = 'Your bank needs you to approve this payment.',
    this.authorizeButton = 'Continue to your bank',
    this.otpMessage = 'Enter the one-time password sent to your phone.',
    this.otpLabel = 'One-time password',
    this.otpButton = 'Confirm',
    this.unconfirmedTitle = 'Payment not confirmed yet',
    this.unconfirmedMessage =
        'It may still go through. Check again before paying another way.',
    this.checkAgainButton = 'Check again',
    this.succeededTitle = 'Payment successful',
    this.doneButton = 'Done',
    this.failedTitle = 'Payment failed',
    this.failedMessage = 'You have not been charged.',
    this.tryAgainButton = 'Try again',
    this.referenceLabel = 'Reference',
    this.fieldLabel = defaultFieldLabel,
    this.fieldHint = defaultFieldHint,
    this.fieldError = defaultFieldError,
    this.payButton = defaultPayButton,
    this.useOperator = defaultUseOperator,
    this.formatAmount = defaultFormatAmount,
    this.describeError = defaultDescribeError,
  });

  /// Label above the amount.
  final String amountLabel;

  /// Label above the payment methods.
  final String methodLabel;

  /// Name of the card method.
  final String cardMethod;

  /// Pay button while the payment is being sent.
  final String sending;

  /// Title while waiting.
  final String waitingTitle;

  /// Instructions while waiting for mobile money approval.
  final String waitingForPhone;

  /// Message while waiting for a card payment.
  final String waitingForCard;

  /// Message while looking up a payment whose details are not known yet.
  final String waitingForResult;

  /// Message when the bank requires authorization.
  final String authorizeMessage;

  /// Button that opens the bank's page.
  final String authorizeButton;

  /// Instructions for the one-time password.
  final String otpMessage;

  /// Label of the one-time password field.
  final String otpLabel;

  /// Button that submits the one-time password.
  final String otpButton;

  /// Title when the result is not known.
  final String unconfirmedTitle;

  /// Message when the result is not known.
  final String unconfirmedMessage;

  /// Button that checks the payment again.
  final String checkAgainButton;

  /// Title after success.
  final String succeededTitle;

  /// Button that leaves the checkout.
  final String doneButton;

  /// Title after failure.
  final String failedTitle;

  /// Message after failure when Lenco gave no reason.
  final String failedMessage;

  /// Button that returns to the form.
  final String tryAgainButton;

  /// Label before the payment reference.
  final String referenceLabel;

  /// Label of a text field.
  final String Function(LencoCheckoutField field) fieldLabel;

  /// Example text inside an empty field, if any.
  final String? Function(LencoCheckoutField field) fieldHint;

  /// Message under a field with invalid text.
  final String Function(LencoCheckoutField field) fieldError;

  /// Pay button. Receives the formatted amount.
  final String Function(String amount) payButton;

  /// Offers to switch to the operator the phone number belongs to.
  final String Function(MobileMoneyOperator operator) useOperator;

  /// Formats an amount in major units.
  final String Function(num amount, String currency) formatAmount;

  /// Explains to the customer why a payment was rejected.
  final String Function(LencoException error) describeError;

  /// Name of a payment method.
  String methodName(LencoPaymentMethod method) => switch (method) {
    LencoMobileMoneyMethod(:final network) => network.displayName,
    LencoCardMethod() => cardMethod,
  };

  /// English field labels.
  static String defaultFieldLabel(LencoCheckoutField field) => switch (field) {
    LencoCheckoutField.phone => 'Phone number',
    LencoCheckoutField.cardNumber => 'Card number',
    LencoCheckoutField.cardExpiry => 'Expiry date',
    LencoCheckoutField.cardCvv => 'Security code',
    LencoCheckoutField.email => 'Email',
    LencoCheckoutField.firstName => 'First name',
    LencoCheckoutField.lastName => 'Last name',
    LencoCheckoutField.streetAddress => 'Street address',
    LencoCheckoutField.city => 'City or town',
    LencoCheckoutField.postalCode => 'Postal code',
    LencoCheckoutField.country => 'Country code',
  };

  /// English field hints.
  static String? defaultFieldHint(LencoCheckoutField field) => switch (field) {
    LencoCheckoutField.cardExpiry => 'MM/YY',
    LencoCheckoutField.country => 'ZM',
    _ => null,
  };

  /// English field errors.
  static String defaultFieldError(LencoCheckoutField field) => switch (field) {
    LencoCheckoutField.phone => 'Enter a full phone number',
    LencoCheckoutField.cardNumber => 'Check the card number',
    LencoCheckoutField.cardExpiry => 'Enter a future date as MM/YY',
    LencoCheckoutField.cardCvv => 'Enter the 3 or 4 digits',
    LencoCheckoutField.email => 'Enter a valid email',
    LencoCheckoutField.country => 'Use two letters, such as ZM',
    _ => 'Required',
  };

  /// `Pay ZMW 50.00`.
  static String defaultPayButton(String amount) => 'Pay $amount';

  /// `Use Airtel Money for this number`.
  static String defaultUseOperator(MobileMoneyOperator operator) =>
      'Use ${operator.displayName} for this number';

  /// `ZMW 1,250.00`.
  static String defaultFormatAmount(num amount, String currency) {
    final [whole, cents] = amount.toStringAsFixed(2).split('.');
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+$)'),
      (_) => ',',
    );
    return '${currency.toUpperCase()} $grouped.$cents';
  }

  /// English explanations that never expose technical details.
  static String defaultDescribeError(LencoException error) => switch (error) {
    LencoNetworkException() =>
      'No connection. You have not been charged. Try again.',
    LencoRateLimitException() =>
      'Too many attempts. Wait a moment, then retry.',
    LencoValidationException(:final message) when message.isNotEmpty => message,
    _ => 'Payments are not available right now. You have not been charged.',
  };
}
