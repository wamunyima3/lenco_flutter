import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:meta/meta.dart';

/// Where a checkout is. Use `switch` to handle every case.
@immutable
sealed class LencoCheckoutState {
  const LencoCheckoutState();
}

/// The customer is filling in the form.
class LencoCheckoutEditing extends LencoCheckoutState {
  /// Creates the state.
  const LencoCheckoutEditing({this.error});

  /// Why the last attempt was rejected, if it was. No money moved.
  final LencoException? error;
}

/// The payment is being sent.
class LencoCheckoutSubmitting extends LencoCheckoutState {
  /// Creates the state.
  const LencoCheckoutSubmitting(this.reference);

  /// Reference of the payment.
  final String reference;
}

/// The payment was sent, and the customer or Lenco has to finish it.
class LencoCheckoutWaiting extends LencoCheckoutState {
  /// Creates the state.
  const LencoCheckoutWaiting(this.reference, {this.collection, this.error});

  /// Reference of the payment.
  final String reference;

  /// Latest known details. Null when the connection dropped while sending.
  final LencoCollection? collection;

  /// Why the last one-time password was rejected, if it was.
  final LencoException? error;

  /// Whether the customer must enter a one-time password.
  bool get needsOtp => collection?.status == LencoCollectionStatus.otpRequired;

  /// Where the customer must authorize the card, if required.
  Uri? get authorizationUrl =>
      collection?.status == LencoCollectionStatus.threeDsAuthRequired
      ? collection?.authorizationUrl
      : null;
}

/// Checking stopped before the result was known. The payment may still
/// complete, so do not treat this as a failure.
class LencoCheckoutUnconfirmed extends LencoCheckoutState {
  /// Creates the state.
  const LencoCheckoutUnconfirmed(this.reference, {this.collection, this.error});

  /// Reference of the payment.
  final String reference;

  /// Latest known details. Null when Lenco never confirmed receiving it.
  final LencoCollection? collection;

  /// Why checking stopped, or null if it simply took too long.
  final LencoException? error;
}

/// The payment succeeded.
class LencoCheckoutSucceeded extends LencoCheckoutState {
  /// Creates the state.
  const LencoCheckoutSucceeded(this.collection);

  /// The completed payment. Confirm it on your server before delivering.
  final LencoCollection collection;
}

/// The payment failed. No money moved.
class LencoCheckoutFailed extends LencoCheckoutState {
  /// Creates the state.
  const LencoCheckoutFailed(this.collection);

  /// The failed payment, with its `reasonForFailure`.
  final LencoCollection collection;
}
