import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/src/services/collection_poller.dart';
import 'package:lenco_flutter/src/ui/card_input.dart';
import 'package:lenco_flutter/src/ui/checkout_gateway.dart';
import 'package:lenco_flutter/src/ui/checkout_state.dart';
import 'package:lenco_flutter/src/ui/payment_method.dart';
import 'package:lenco_flutter/src/utils/request_values.dart';

/// Runs a checkout without any widgets.
///
/// Build your own UI by listening to this, or pass it to `LencoCheckout`.
/// It never charges twice: a new reference is only used after Lenco confirms
/// that the previous attempt failed or was rejected.
class LencoCheckoutController extends ChangeNotifier {
  /// Creates a checkout for [amount], in major units.
  LencoCheckoutController({
    required this.gateway,
    required num amount,
    this.currency = 'ZMW',
    this.country = 'zm',
    List<LencoPaymentMethod>? methods,
    this.payer = const LencoPayer(),
    this.redirectUrl,
    this.createReference = LencoReference.generate,
    this.pollInterval = const Duration(seconds: 5),
    this.pollTimeout = const Duration(minutes: 5),
    String phone = '',
  }) : amount = RequestValues.amount(amount),
       methods = List.unmodifiable(
         methods ?? LencoPaymentMethod.mobileMoney(country: country),
       ),
       _phone = phone {
    if (this.methods.isEmpty) {
      throw ArgumentError.value(methods, 'methods', 'Must not be empty');
    }
    _method = this.methods.length == 1 ? this.methods.single : _detect(phone);
    _card = LencoCardInput(country: country.toUpperCase());
  }

  /// Sends the payments.
  final LencoCheckoutGateway gateway;

  /// Amount in major units.
  final num amount;

  /// Three-letter currency code.
  final String currency;

  /// Two-letter country code for mobile money.
  final String country;

  /// Methods the customer can choose from.
  final List<LencoPaymentMethod> methods;

  /// What is already known about the customer.
  final LencoPayer payer;

  /// Where to send the customer after card authorization.
  final Uri? redirectUrl;

  /// Creates the reference for a new payment, just before it is sent.
  ///
  /// Save the reference here if you want to [resume] after an app restart.
  final String Function() createReference;

  /// How often to check a payment that is waiting.
  final Duration pollInterval;

  /// How long to keep checking before giving up.
  final Duration pollTimeout;

  LencoCheckoutState _state = const LencoCheckoutEditing();
  LencoPaymentMethod? _method;
  String _phone;
  LencoCardInput _card = const LencoCardInput();
  String? _unresolvedReference;
  StreamSubscription<LencoCollection>? _polling;
  bool _isDisposed = false;

  /// Where the checkout is.
  LencoCheckoutState get state => _state;

  /// The chosen method, if any.
  LencoPaymentMethod? get method => _method;

  /// The phone number for mobile money.
  String get phone => _phone;

  /// The card details typed so far. The card itself is forgotten as soon as
  /// Lenco accepts the payment.
  LencoCardInput get card => _card;

  /// Whether the customer can change the form.
  bool get isEditing => _state is LencoCheckoutEditing;

  /// Operator suggested by the phone number, when it differs from the choice.
  MobileMoneyOperator? get suggestedOperator {
    final detected = MobileMoneyOperator.detect(_phone, country: country);
    return switch (_method) {
      LencoMobileMoneyMethod(:final network) when detected != network =>
        detected,
      _ => null,
    };
  }

  /// Whether the form is complete enough to [pay].
  bool get canPay =>
      isEditing &&
      switch (_method) {
        LencoMobileMoneyMethod() => LencoPhone.isValid(
          _phone,
          country: country,
        ),
        LencoCardMethod() => _card.isComplete(payer),
        null => false,
      };

  /// Chooses how to pay.
  void selectMethod(LencoPaymentMethod method) {
    if (!isEditing || !methods.contains(method)) return;
    _method = method;
    _set(const LencoCheckoutEditing());
  }

  /// Updates the phone number, and picks the operator if none is chosen.
  set phone(String value) {
    if (!isEditing || value == _phone) return;
    _phone = value;
    _method ??= _detect(value);
    _set(const LencoCheckoutEditing());
  }

  /// Updates the card details.
  set card(LencoCardInput value) {
    if (!isEditing) return;
    _card = value;
    _set(const LencoCheckoutEditing());
  }

  /// Sends the payment and follows it to the end.
  ///
  /// Does nothing unless [canPay] is true.
  Future<void> pay() async {
    if (!canPay) return;
    final isRepeat = _unresolvedReference != null;
    final reference =
        _unresolvedReference ?? RequestValues.reference(createReference());
    final send = _request(reference);
    _set(LencoCheckoutSubmitting(reference));

    try {
      final collection = await send();
      _unresolvedReference = reference;
      _receive(reference, collection);
      if (!collection.status.isFinal) _poll(reference);
    } on LencoException catch (error) {
      final alreadySent =
          isRepeat && error.code == LencoErrorCode.invalidOrDuplicateReference;
      if (error.isOutcomeUnknown || alreadySent) {
        _confirm(reference);
      } else {
        // Rejecting a repeat says nothing about the first attempt, which may
        // still go through. Keep its reference in that case.
        if (!isRepeat) _unresolvedReference = null;
        _set(LencoCheckoutEditing(error: error));
      }
    } on Exception {
      // A custom gateway failed in a way we cannot interpret. The payment may
      // have gone through, so find out instead of offering to pay again.
      _confirm(reference);
    }
  }

  /// Sends the one-time password when the state's `needsOtp` is true.
  Future<void> submitOtp(String otp) async {
    final waiting = _state;
    if (waiting is! LencoCheckoutWaiting || !waiting.needsOtp) return;
    final reference = waiting.reference;
    final collection = waiting.collection!;
    try {
      final next = await gateway.submitOtp(
        collectionId: collection.id,
        otp: otp.trim(),
      );
      if (!_isWaitingFor(reference)) return;
      _receive(reference, next);
      if (!next.status.isFinal) _poll(reference);
    } on LencoException catch (error) {
      if (!_isWaitingFor(reference)) return;
      if (error.isOutcomeUnknown) {
        _poll(reference);
      } else {
        _set(
          LencoCheckoutWaiting(reference, collection: collection, error: error),
        );
      }
    } on Exception {
      // A custom gateway failed in a way we cannot interpret.
      if (_isWaitingFor(reference)) _poll(reference);
    }
  }

  /// Follows a payment that was started earlier.
  ///
  /// Does nothing while another payment is being sent.
  void resume(String reference) {
    if (_state is! LencoCheckoutSubmitting) _confirm(reference);
  }

  /// Checks again after [LencoCheckoutUnconfirmed] or while waiting.
  void checkAgain() {
    final reference = switch (_state) {
      LencoCheckoutWaiting(:final reference) => reference,
      LencoCheckoutUnconfirmed(:final reference) => reference,
      _ => null,
    };
    if (reference != null) _poll(reference);
  }

  /// Returns to the form, unless the payment is being sent or has succeeded.
  ///
  /// If the last payment is still unconfirmed, paying again reuses its
  /// reference, so Lenco cannot accept both.
  void edit() {
    if (_state is LencoCheckoutSubmitting || _state is LencoCheckoutSucceeded) {
      return;
    }
    unawaited(_polling?.cancel());
    _set(const LencoCheckoutEditing());
  }

  Future<LencoCollection> Function() _request(String reference) {
    switch (_method!) {
      case LencoMobileMoneyMethod(:final network):
        return () => gateway.payWithMobileMoney(
          amount: amount,
          currency: currency,
          reference: reference,
          phone: LencoPhone.normalize(_phone, country: country),
          operator: network,
          country: country,
        );
      case LencoCardMethod():
        final payment = _card.toPayment(
          amount: amount,
          currency: currency,
          reference: reference,
          payer: payer,
          redirectUrl: redirectUrl,
        );
        return () => gateway.payWithCard(payment);
    }
  }

  void _confirm(String reference) {
    _unresolvedReference = reference;
    _set(LencoCheckoutWaiting(reference));
    _poll(reference);
  }

  void _poll(String reference) {
    if (_isDisposed) return;
    unawaited(_polling?.cancel());
    if (_state is! LencoCheckoutWaiting) {
      _set(LencoCheckoutWaiting(reference, collection: _known));
    }
    LencoException? error;
    _polling =
        pollCollection(
          () => gateway.getStatus(reference),
          interval: pollInterval,
          timeout: pollTimeout,
        ).listen(
          (collection) => _receive(reference, collection),
          onError: (Object e) => error = e is LencoException ? e : null,
          onDone: () {
            if (_state is LencoCheckoutWaiting) {
              _set(
                LencoCheckoutUnconfirmed(
                  reference,
                  collection: _known,
                  error: error,
                ),
              );
            }
          },
        );
  }

  void _receive(String reference, LencoCollection collection) {
    // Lenco has the payment, so the card is no longer needed.
    _card = _card.withoutCard();
    if (collection.status.isFinal) {
      _unresolvedReference = null;
      // An older check must not overwrite the result.
      unawaited(_polling?.cancel());
    }
    _set(switch (collection.status) {
      LencoCollectionStatus.successful => LencoCheckoutSucceeded(collection),
      LencoCollectionStatus.failed => LencoCheckoutFailed(collection),
      _ => LencoCheckoutWaiting(reference, collection: _merge(collection)),
    });
  }

  /// Status checks omit the card authorization URL, so keep the one we have.
  LencoCollection _merge(LencoCollection next) {
    final previous = _known;
    if (next.authorizationUrl != null || previous?.authorizationUrl == null) {
      return next;
    }
    return LencoCollection.fromJson({
      ...next.raw,
      'meta': previous!.raw['meta'],
    });
  }

  /// The payment being followed, as last seen.
  LencoCollection? get _known => switch (_state) {
    LencoCheckoutWaiting(:final collection) => collection,
    LencoCheckoutUnconfirmed(:final collection) => collection,
    _ => null,
  };

  bool _isWaitingFor(String reference) => switch (_state) {
    LencoCheckoutWaiting(reference: final current) => current == reference,
    _ => false,
  };

  LencoPaymentMethod? _detect(String phone) {
    final detected = MobileMoneyOperator.detect(phone, country: country);
    final method = detected == null ? null : LencoMobileMoneyMethod(detected);
    return methods.contains(method) ? method : null;
  }

  void _set(LencoCheckoutState state) {
    if (_isDisposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _card = const LencoCardInput();
    unawaited(_polling?.cancel());
    super.dispose();
  }
}
