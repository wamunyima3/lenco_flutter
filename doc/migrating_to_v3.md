# Migrating to v3

v3 is a rewrite. Several v2 features could never have worked, because they used
hosts, routes or fields that Lenco does not have.

## Check your amounts first

The v2 README said amounts were in minor units. **Lenco uses major units.** If
you multiplied by 100, stop, or customers will be charged 100 times too much.

```dart
await lenco.collections.createMobileMoneyCollection(
  amount: 50, // K50. In v2 this was the string '50'.
  reference: reference,
  phone: '0961111111',
  operator: MobileMoneyOperator.mtn,
);
```

## What changed

| v2 | v3 |
|---|---|
| `lenco.payments` | `lenco.transfers` |
| `lenco.recipients` | `lenco.transferRecipients` |
| `lenco.*V1`, `LencoApiVersion` | Removed. Lenco v2 is the only version |
| `lenco.virtualAccounts`, `transferToLencoMoney`, bulk transfers | Removed. Lenco v2 has no such routes |
| `CollectionRequest(...)` | Named arguments |
| Amounts as `String` | `num`, in major units |
| `operator: 'mtn'` | `operator: MobileMoneyOperator.mtn` |
| `status == 'success'` | `status == LencoTransferStatus.successful` |
| `bankCode` | `bankId`, from `lenco.banks.getBanks()` |
| `startDate`, `endDate`, `limit` | `from`, `to` as `DateTime`. Lenco sets the page size |
| `createCardCollection(request, cardNumber: ...)` | `createCardCollection(LencoCardPayment(...))`, now encrypted |
| Lists | `LencoPage`, a list that also has `total` and `hasNextPage` |
| `Map` results such as `balance['available']` | Typed, such as `balance.availableBalance` |
| `debugMode`, `onRequest`, `onResponse` | `logger`, or your own `httpClient` |
| `LencoValidationException.errors` | `message`, `code` and `response` |

## Behaviour to know about

- Payments and transfers are no longer retried after a timeout or server error.
  Check `isOutcomeUnknown`, then look the reference up.
- Responses with `status: false` now throw a `LencoException` instead of a plain
  `Exception`.
- The client can be used again after `close()`.
- Unknown values from Lenco become `unknown` instead of an error. The original
  is in `raw`.
