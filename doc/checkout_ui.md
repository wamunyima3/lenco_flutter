# Checkout UI

Import `package:lenco_flutter/lenco_flutter_ui.dart`. If you never import it,
none of it is added to your app.

## Create a controller

The controller runs the payment. Create it in a `State` and dispose it there.

```dart
final checkout = LencoCheckoutController(
  gateway: LencoClientGateway(lenco),
  amount: 1250,
  phone: '0961111111', // Optional. Also picks the operator.
);
```

It never charges twice. If the connection drops while paying, it looks the
payment up by its reference. It only uses a new reference once Lenco confirms
that the last attempt failed or was rejected.

## Accept cards

Add the card method, and open the bank's page when it is needed:

```dart
final checkout = LencoCheckoutController(
  gateway: LencoClientGateway(lenco),
  amount: 1250,
  methods: [...LencoPaymentMethod.mobileMoney(), const LencoCardMethod()],
  redirectUrl: Uri.parse('https://example.com/paid'),
  // The form only asks for what you leave out.
  payer: const LencoPayer(
    email: 'ada@example.com',
    firstName: 'Ada',
    lastName: 'Phiri',
  ),
);
final widget = LencoCheckout(
  controller: checkout,
  onAuthorize: (url) => openInBrowser(url), // For example with url_launcher.
);
```

Taking card numbers in your app brings PCI DSS duties. Ask Lenco what applies
to you before you go live.

## Match your brand

Colours, text and fields come from your `ThemeData`. To change only the
checkout, add a theme extension:

```dart
final theme = ThemeData(colorSchemeSeed: Colors.teal);
final appTheme = theme.copyWith(
  extensions: [
    LencoCheckoutTheme.from(theme).copyWith(
      radius: BorderRadius.circular(16),
      gap: 12,
    ),
  ],
);
```

If your app uses `package:material_ui`, the checkout works but cannot see your
theme, because that package has its own `Theme` class. Wrap the checkout in the
`Theme` from `package:flutter/material.dart` to style it.

## Change or translate the text

```dart
final strings = LencoCheckoutStrings(
  methodLabel: 'Choose how to pay',
  payButton: (amount) => 'Pay $amount now',
  fieldLabel: (field) => field == LencoCheckoutField.phone
      ? 'Mobile money number'
      : LencoCheckoutStrings.defaultFieldLabel(field),
);
```

## Replace a part

Each builder receives the default widget, so you can wrap it or ignore it:

```dart
final builders = LencoCheckoutBuilders(
  // Show operator logos.
  methodIcon: (context, method, isSelected, child) => switch (method) {
    LencoMobileMoneyMethod(:final network) => Image.asset(
      'assets/${network.value}.png',
      width: 24,
    ),
    LencoCardMethod() => child,
  },
  // Add a note under the pay button.
  payButton: (context, checkout, child) => Column(
    children: [child, const Text('Refunds take 3 days')],
  ),
);
```

There is a builder for the amount, method list, method tile, method icon, text
fields, card form, error, pay button, and the waiting, one-time password,
unconfirmed, success and failure messages.

## Use your own layout

Every part is a public widget. Put the ones you want in a `LencoCheckoutScope`:

```dart
final layout = LencoCheckoutScope(
  controller: checkout,
  child: const Column(
    children: [
      LencoCheckoutTextField(LencoCheckoutField.phone),
      LencoCheckoutError(),
      LencoPayButton(),
      LencoCheckoutStatus(),
    ],
  ),
);
```

## Use your own widgets

Listen to the controller and handle each state. The compiler tells you if you
miss one:

```dart
String describe(LencoCheckoutState state) => switch (state) {
  LencoCheckoutEditing() => 'Fill in the form',
  LencoCheckoutSubmitting() => 'Sending',
  LencoCheckoutWaiting(needsOtp: true) => 'Enter the one-time password',
  LencoCheckoutWaiting() => 'Approve on your phone',
  LencoCheckoutUnconfirmed() => 'Not confirmed yet, check again',
  LencoCheckoutSucceeded() => 'Paid',
  LencoCheckoutFailed(:final collection) =>
    collection.reasonForFailure ?? 'Failed',
};
```

## Continue after a restart

Save the reference when it is created, and pass it to `resume` later:

```dart
final checkout = LencoCheckoutController(
  gateway: LencoClientGateway(lenco),
  amount: 1250,
  createReference: () {
    final reference = LencoReference.generate('order-42');
    save(reference);
    return reference;
  },
);
checkout.resume(savedReference);
```

## Use your own endpoints

If your backend has its own routes, implement `LencoCheckoutGateway`. Throw a
`LencoException` for failures, and set `isOutcomeUnknown` when the payment may
have been sent.
