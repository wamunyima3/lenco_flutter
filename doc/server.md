# Run your own server

Lenco can refuse API requests from IP addresses you have not whitelisted. Your customers' phones all have different addresses, so an app that calls Lenco directly gets:

```json
{ "status": false, "errorCode": "09", "message": "IP Address is not whitelisted", "data": null }
```

Put a small server in between:

```
Customer's app  ->  your server (one whitelisted address)  ->  Lenco
```

It also keeps your API key out of the app, where anyone could extract it.

[`example/server/server.mjs`](../example/server/server.mjs) is that server. It
needs Node 20 or later and no packages.

## Try it

```sh
LENCO_API_KEY=your_key DEMO_TOKEN=demo node example/server/server.mjs
```

Your computer's public IP address must be whitelisted if Lenco requires it for your key. With a live key, payments are real.

## Connect your app

```dart
final lenco = LencoClient.proxy(
  baseUrl: 'https://payments.example.com',
  headers: () async => {'Authorization': 'Bearer ${await sessionToken()}'},
);
```

`sessionToken()` is your own function. It returns the signed-in customer's token. For the demo, return `demo`.

Create the order on your server first, then use its ID at the start of the payment reference: `order1-x7f3`. Use a new ending for each attempt. Order IDs must not contain `-`.

## Before you go live

1. **Replace the marked part of `server.mjs`** with your own sign-in, database and delivery. The sample keeps orders in memory, so they are lost on restart. Save "paid" and deliver in one step, so a crash cannot lose an order.
2. **Do not set `DEMO_TOKEN`.**
3. **Run it somewhere with a fixed outgoing IP address,** such as a small VPS. Many serverless hosts do not give you one by default.
4. **Use HTTPS,** for example with Caddy or nginx in front.
5. **Whitelist the server's address with Lenco.** Run `curl https://api.ipify.org` on the server to see it.
6. **Set your Lenco webhook** to `https://payments.example.com/webhook`, so a payment counts even if the customer closes the app.

## What it checks

- The customer is signed in, and the order is theirs.
- The price comes from your order, not from the app.
- An order that is already paid cannot be paid again. Two attempts started at the same moment can still both go through, so refund any extra payment.
- Lenco confirms the status, amount and currency before anything is delivered.
- Webhooks have a valid signature.
- Only checkout requests are forwarded, never transfers.

Its tests use a simulated Lenco API and cover mobile money and webhooks, but not
cards or one-time passwords. Try a small real payment before you launch.
