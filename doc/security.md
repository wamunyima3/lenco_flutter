# Security

## Use a backend in production

Your API key can move money. Do not ship it in an app: asset files, `.env`
files and `--dart-define` values can all be extracted from a release build.

Put a small backend between the app and Lenco, and use `LencoClient.proxy`. The
backend must:

1. Check who the user is.
2. Allow only the routes the app needs. For a checkout these are
   `POST /collections/mobile-money`, `POST /collections/mobile-money/submit-otp`,
   `POST /collections/card`, `GET /encryption-key` and
   `GET /collections/status/{reference}`. Never forward `/transfers`.
3. Check the amount against your own order. An app can be modified to send a
   smaller one. Card payments are encrypted, so check their amount when you
   confirm the payment.
4. Add the `Authorization: Bearer <key>` header, forward the request, and return
   Lenco's status code and body unchanged.

Ask Lenco to allow only your backend's IP address for the live key.

The [server guide](server.md) has an example that does all of this.

## Confirm payments on the server

Success in the app is for the customer to see. Before you deliver anything,
confirm the status, amount and currency on your server, with a webhook or with
`GET /collections/status/{reference}`.

## Verify webhooks

Lenco signs each webhook. In a Dart backend, pass the body exactly as received:

```dart
final verifier = LencoWebhookVerifier(apiKey: apiKey);
final event = verifier.parse(body: body, signature: signature);
if (event.collection case LencoCollection(
  status: LencoCollectionStatus.successful,
  :final reference?,
)) {
  await fulfil(reference);
}
```

The signature is in the `X-Lenco-Signature` header. Lenco can send the same
event more than once, so ignore references you have already handled.

`lenco_flutter` depends on Flutter, so a pure Dart server cannot install it. The
check is an HMAC-SHA512 of the body. Its key is the hex SHA-256 of your API key.

## What the SDK does

- Encrypts cards on the device with Lenco's public key.
- Hides keys, cards, names and phone numbers in logs, which are off by default.
- Never prints an API key or card in `toString`.
