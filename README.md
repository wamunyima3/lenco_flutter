# Lenco Flutter

[![pub package](https://img.shields.io/pub/v/lenco_flutter.svg)](https://pub.dev/packages/lenco_flutter)
[![CI](https://github.com/wamunyima3/lenco_flutter/actions/workflows/test.yaml/badge.svg)](https://github.com/wamunyima3/lenco_flutter/actions/workflows/test.yaml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://github.com/wamunyima3/lenco_flutter/blob/main/LICENSE)

Accept mobile money and card payments, send transfers and verify webhooks with
[Lenco](https://lenco.co), in Zambia and Malawi. Unofficial, and made by
[Wamunyima Mukelabai](https://www.wamunyimamukelabai.com/). Not affiliated with or
endorsed by Lenco.

- **Everything the API returns.** Typed models, plus the untouched JSON in `raw`.
- **Safe with money.** A payment is never repeated when its outcome is unknown.
- **Checked against Lenco's docs.** Tests compare every request with the
  published v2 reference.
- **Optional checkout UI.** Use it whole, change any part, or bring your own.
- **All platforms.** Android, iOS, web, macOS, Windows and Linux.

Upgrading from v2? Read the [migration guide](https://github.com/wamunyima3/lenco_flutter/blob/main/doc/migrating_to_v3.md).

> **Releasing an app? You need a small server.** Lenco can refuse requests from
> IP addresses you have not whitelisted, so an app that calls it directly may
> work for you and fail for your customers. The
> [server guide](https://github.com/wamunyima3/lenco_flutter/blob/main/doc/server.md)
> has one you can copy.

## Install

```bash
flutter pub add lenco_flutter
```

## Accept a payment

```dart
import 'package:lenco_flutter/lenco_flutter.dart';

final lenco = LencoClient.sandbox(apiKey: apiKey);
final reference = LencoReference.generate('order-42');

// The customer gets a prompt on their phone.
await lenco.collections.createMobileMoneyCollection(
  amount: 50, // Fifty kwacha. Amounts are in major units, not ngwee.
  reference: reference,
  phone: '0961111111',
  operator: MobileMoneyOperator.mtn,
);

// Follow it until the customer approves or declines.
final payment = await lenco.collections.watchCollection(reference).last;
if (payment.status == LencoCollectionStatus.successful) {
  print('Paid ${payment.amount} ${payment.currency}');
} else {
  print(payment.reasonForFailure ?? 'Not confirmed yet');
}
```

## Show the checkout

```dart
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

final checkout = LencoCheckoutController(
  gateway: LencoClientGateway(lenco),
  amount: 50,
);

final page = Scaffold(
  body: LencoCheckout(
    controller: checkout,
    onSucceeded: (payment) => print('Paid ${payment.reference}'),
  ),
);
```

It follows your app's theme, and handles lost connections, one-time passwords
and customers who leave the app to approve. To add cards, restyle it, translate
it or replace any part, see the
[checkout guide](https://github.com/wamunyima3/lenco_flutter/blob/main/doc/checkout_ui.md).

## Keep your API key off the device

Anyone can extract a key from a released app, and Lenco's docs say not to call
the API from a frontend. Live keys may also only work from IP addresses you
have allowed. In production, send requests through your own backend:

```dart
final lenco = LencoClient.proxy(
  baseUrl: 'https://api.example.com/lenco',
  headers: () async => {'Authorization': 'Bearer ${await sessionToken()}'},
);
```

The rest of the SDK works the same. The
[server guide](https://github.com/wamunyima3/lenco_flutter/blob/main/doc/server.md)
has an example backend. The
[security guide](https://github.com/wamunyima3/lenco_flutter/blob/main/doc/security.md)
explains what the backend must do, and how to verify webhooks.

## Handle errors

Every failed request throws a `LencoException`:

```dart
try {
  await lenco.transfers.transferToMobileMoney(
    accountId: accountId,
    amount: 120.50,
    reference: reference,
    phone: '0971111111',
    operator: MobileMoneyOperator.airtel,
  );
} on LencoException catch (error) {
  if (error.isOutcomeUnknown) {
    // The connection dropped, but the money may have moved. Look it up
    // instead of sending it again.
    final transfer = await lenco.transfers.getTransferStatus(reference);
    print(transfer.status);
  } else if (error.code == LencoErrorCode.insufficientFunds) {
    print('Not enough money in the account');
  } else {
    print(error.message);
  }
}
```

| Exception | When |
|---|---|
| `LencoValidationException` | Lenco rejected the request (400, 422) |
| `LencoAuthenticationException` | Bad key, or an IP address that is not allowed (401, 403) |
| `LencoNotFoundException` | No such record (404, or 400 for an unknown payment) |
| `LencoRateLimitException` | Too many requests (429) |
| `LencoServerException` | Lenco had a problem (5xx) |
| `LencoNetworkException` | Offline, or no answer in time |
| `LencoParseException` | The answer was not in the documented format |

Lookups are retried for you. Payments and transfers are retried only when Lenco
says it did not process them.

## Everything else

Each of Lenco's v2 endpoints has a method. The
[quick reference](https://github.com/wamunyima3/lenco_flutter/blob/main/QUICK_REFERENCE.md)
lists them all. For an endpoint the SDK does not have yet, use `lenco.rest`:

```dart
final response = await lenco.rest.get('some/new-endpoint', query: {'page': 1});
print(response.data);
```

## Test your integration

Mobile money is confirmed against Lenco's live API. Card payments, one-time
passwords and transfers are not yet, so try them in the sandbox before you go
live, and [report](https://github.com/wamunyima3/lenco_flutter/issues) anything
that differs.

Sandbox test numbers, from [Lenco's docs](https://lenco-api.readme.io/v2.0/reference/test-cards-and-accounts):

| Phone | Operator | Result |
|---|---|---|
| 0961111111 | MTN | Successful |
| 0962222222 | MTN | Failed: not enough funds |
| 0971111111 | Airtel | Successful |
| 0972222222 | Airtel | Failed: incorrect PIN |

In your own tests, pass a `MockClient` from `package:http/testing.dart` as the
`httpClient` of `LencoClient`.

## Help

Report problems on [GitHub](https://github.com/wamunyima3/lenco_flutter/issues).
To contribute, read the
[contributing guide](https://github.com/wamunyima3/lenco_flutter/blob/main/CONTRIBUTING.md).
Released under the MIT license.
