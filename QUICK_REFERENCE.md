# Quick reference

Every method, and the Lenco v2 endpoint it calls. `lenco` is a `LencoClient`.

| Method | Endpoint |
|---|---|
| **`lenco.collections`** | |
| `createMobileMoneyCollection` | `POST /collections/mobile-money` |
| `submitMobileMoneyOtp` | `POST /collections/mobile-money/submit-otp` |
| `createCardCollection` | `GET /encryption-key`, then `POST /collections/card` |
| `createEncryptedCardCollection` | `POST /collections/card` |
| `getCollections` | `GET /collections` |
| `getCollectionById` | `GET /collections/{id}` |
| `getCollectionStatus`, `watchCollection` | `GET /collections/status/{reference}` |
| **`lenco.transfers`** | |
| `transferToBankAccount` | `POST /transfers/bank-account` |
| `transferToMobileMoney` | `POST /transfers/mobile-money` |
| `transferToLencoMerchant` | `POST /transfers/lenco-merchant` |
| `transferBetweenAccounts` | `POST /transfers/account` |
| `getTransfers` | `GET /transfers` |
| `getTransferById` | `GET /transfers/{id}` |
| `getTransferStatus` | `GET /transfers/status/{reference}` |
| **`lenco.transferRecipients`** | |
| `createBankAccountRecipient` | `POST /transfer-recipients/bank-account` |
| `createMobileMoneyRecipient` | `POST /transfer-recipients/mobile-money` |
| `createLencoMerchantRecipient` | `POST /transfer-recipients/lenco-merchant` |
| `getRecipients` | `GET /transfer-recipients` |
| `getRecipientById` | `GET /transfer-recipients/{id}` |
| **`lenco.resolve`** | |
| `bankAccount` | `POST /resolve/bank-account` |
| `mobileMoney` | `POST /resolve/mobile-money` |
| `lencoMerchant` | `POST /resolve/lenco-merchant` |
| **`lenco.accounts`** | |
| `getAccounts` | `GET /accounts` |
| `getAccountById` | `GET /accounts/{id}` |
| `getAccountBalance` | `GET /accounts/{id}/balance` |
| **`lenco.transactions`** | |
| `getTransactions` | `GET /transactions` |
| `getTransactionById` | `GET /transactions/{id}` |
| **`lenco.settlements`** | |
| `getSettlements` | `GET /settlements` |
| `getSettlementById` | `GET /settlements/{id}` |
| **`lenco.banks`** | |
| `getBanks` | `GET /banks` |
| **`lenco.encryption`** | |
| `getEncryptionKey` | `GET /encryption-key` |

## Common tasks

Check a name before sending money:

```dart
final account = await lenco.resolve.mobileMoney(
  phone: '0961111111',
  operator: MobileMoneyOperator.mtn,
);
print(account.accountName);
```

Read every page of a list:

```dart
final collections = LencoPage.all(
  (page) => lenco.collections.getCollections(
    page: page,
    status: LencoCollectionStatus.successful,
  ),
);
await for (final collection in collections) {
  print(collection.reference);
}
```

Change timeouts and turn on logs. Personal details and keys are hidden:

```dart
final lenco = LencoClient(
  config: LencoConfig(
    apiKey: apiKey,
    baseUrl: LencoConfig.sandboxUrl,
    timeout: const Duration(seconds: 15),
    logger: debugPrint,
  ),
);
```
