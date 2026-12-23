import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';

import 'support/recording_client.dart';

typedef Call = Future<Object> Function(LencoClient lenco);

final _day = DateTime.utc(2024, 3, 12, 23, 59);

const _payment = LencoCardPayment(
  amount: 10.75,
  currency: 'zmw',
  reference: 'ref-1',
  email: 'customer@example.com',
  firstName: 'Mary',
  lastName: 'Banda',
  billing: LencoBillingAddress(
    streetAddress: '1 Cairo Road',
    city: 'Lusaka',
    postalCode: '10101',
    country: 'zm',
  ),
  card: LencoCard(
    number: '5555 5555 5555 4444',
    expiryMonth: 1,
    expiryYear: 30,
    cvv: '123',
  ),
);

/// Every endpoint in Lenco's v2 reference, called with every option it takes.
final Map<String, List<Call>> _calls = {
  'GET /accounts': [(l) => l.accounts.getAccounts(page: 2)],
  'GET /accounts/{id}': [(l) => l.accounts.getAccountById('id')],
  'GET /accounts/{id}/balance': [(l) => l.accounts.getAccountBalance('id')],
  'GET /banks': [(l) => l.banks.getBanks(country: 'ZM')],
  'GET /encryption-key': [(l) => l.encryption.getEncryptionKey()],
  'GET /transactions': [
    (l) => l.transactions.getTransactions(
      page: 2,
      type: LencoTransactionType.credit,
      from: _day,
      to: _day,
      search: 'rent',
      accountId: 'account',
    ),
  ],
  'GET /transactions/{id}': [(l) => l.transactions.getTransactionById('id')],
  'GET /settlements': [
    (l) => l.settlements.getSettlements(
      page: 2,
      from: _day,
      to: _day,
      status: LencoSettlementStatus.settled,
      type: 'instant',
      collectionType: LencoCollectionType.card,
      country: 'zm',
    ),
  ],
  'GET /settlements/{id}': [(l) => l.settlements.getSettlementById('id')],
  'GET /transfer-recipients': [
    (l) => l.transferRecipients.getRecipients(
      page: 2,
      type: LencoRecipientType.mobileMoney,
      country: 'zm',
    ),
  ],
  'GET /transfer-recipients/{id}': [
    (l) => l.transferRecipients.getRecipientById('id'),
  ],
  'POST /transfer-recipients/bank-account': [
    (l) => l.transferRecipients.createBankAccountRecipient(
      accountNumber: '9130000000000',
      bankId: '002',
      country: 'zm',
    ),
  ],
  'POST /transfer-recipients/mobile-money': [
    (l) => l.transferRecipients.createMobileMoneyRecipient(
      phone: '0961111111',
      operator: MobileMoneyOperator.mtn,
    ),
  ],
  'POST /transfer-recipients/lenco-merchant': [
    (l) => l.transferRecipients.createLencoMerchantRecipient(tillNumber: '1'),
  ],
  'POST /resolve/bank-account': [
    (l) => l.resolve.bankAccount(
      accountNumber: '9130000000000',
      bankId: '002',
      country: 'zm',
    ),
  ],
  'POST /resolve/mobile-money': [
    (l) => l.resolve.mobileMoney(
      phone: '0961111111',
      operator: MobileMoneyOperator.mtn,
    ),
  ],
  'POST /resolve/lenco-merchant': [
    (l) => l.resolve.lencoMerchant(tillNumber: '1'),
  ],
  'GET /transfers': [
    (l) => l.transfers.getTransfers(
      page: 2,
      from: _day,
      to: _day,
      search: 'rent',
      accountId: 'account',
      transferRecipientId: 'recipient',
      type: LencoRecipientType.bankAccount,
      status: LencoTransferStatus.successful,
      country: 'zm',
    ),
  ],
  'GET /transfers/{id}': [(l) => l.transfers.getTransferById('id')],
  'GET /transfers/status/{reference}': [
    (l) => l.transfers.getTransferStatus('reference'),
  ],
  'POST /transfers/bank-account': [
    (l) => l.transfers.transferToBankAccount(
      accountId: 'account',
      amount: 10.75,
      reference: 'ref-1',
      narration: 'Rent',
      accountNumber: '9130000000000',
      bankId: '002',
      country: 'zm',
    ),
    (l) => l.transfers.transferToBankAccount(
      accountId: 'account',
      amount: 10,
      reference: 'ref-1',
      transferRecipientId: 'recipient',
    ),
  ],
  'POST /transfers/mobile-money': [
    (l) => l.transfers.transferToMobileMoney(
      accountId: 'account',
      amount: 10.75,
      reference: 'ref-1',
      narration: 'Rent',
      phone: '0961111111',
      operator: MobileMoneyOperator.mtn,
    ),
    (l) => l.transfers.transferToMobileMoney(
      accountId: 'account',
      amount: 10,
      reference: 'ref-1',
      transferRecipientId: 'recipient',
    ),
  ],
  'POST /transfers/lenco-merchant': [
    (l) => l.transfers.transferToLencoMerchant(
      accountId: 'account',
      amount: 10,
      reference: 'ref-1',
      narration: 'Rent',
      tillNumber: '0000001',
    ),
    (l) => l.transfers.transferToLencoMerchant(
      accountId: 'account',
      amount: 10,
      reference: 'ref-1',
      transferRecipientId: 'recipient',
    ),
  ],
  'POST /transfers/account': [
    (l) => l.transfers.transferBetweenAccounts(
      accountId: 'account',
      creditAccountId: 'other',
      amount: 10,
      reference: 'ref-1',
      narration: 'Savings',
    ),
  ],
  'GET /collections': [
    (l) => l.collections.getCollections(
      page: 2,
      from: _day,
      to: _day,
      status: LencoCollectionStatus.payOffline,
      type: LencoCollectionType.mobileMoney,
      country: 'zm',
    ),
  ],
  'GET /collections/{id}': [(l) => l.collections.getCollectionById('id')],
  'GET /collections/status/{reference}': [
    (l) => l.collections.getCollectionStatus('reference'),
  ],
  'POST /collections/mobile-money': [
    for (final operator in MobileMoneyOperator.values)
      (l) => l.collections.createMobileMoneyCollection(
        amount: 10.75,
        reference: 'ref-1',
        phone: '0961111111',
        operator: operator,
        bearer: LencoFeeBearer.customer,
      ),
  ],
  'POST /collections/card': [
    (l) => l.collections.createEncryptedCardCollection('a.b.c.d.e'),
  ],
};

void main() {
  final spec =
      jsonDecode(File('test/fixtures/lenco_v2_spec.json').readAsStringSync())
          as Map<String, dynamic>;

  test('the SDK covers exactly the documented endpoints', () {
    expect(_calls.keys.toSet(), spec.keys.toSet());
  });

  spec.forEach((endpoint, value) {
    final contract = value as Map<String, dynamic>;
    final example = contract['example'] as Map<String, dynamic>;

    for (final (index, call) in (_calls[endpoint] ?? <Call>[]).indexed) {
      test('$endpoint matches the documentation (${index + 1})', () async {
        final server = RecordingClient.json(example);
        final result = await call(server.lenco());

        final request = server.requests.single;
        final [method, template] = endpoint.split(' ');
        expect(request.method, method);
        expect(
          request.url.path,
          matches(
            '^/access/v2${template.replaceAll(RegExp('{.*?}'), '[^/]+')}\$',
          ),
        );
        expect(request.headers['Authorization'], 'Bearer test-key');
        expect(
          request.url.queryParameters.keys,
          unorderedEquals(contract['query'] as List),
        );
        _expectBody(request.body, contract['body'] as Map<String, dynamic>);
        _expectParsed(result, example);
      });
    }
  });

  test('a card authorization URL is read from the response meta', () async {
    final example =
        (spec['POST /collections/card'] as Map)['example'] as Object;
    final collection = await RecordingClient.json(
      example,
    ).lenco().collections.createEncryptedCardCollection('a.b.c.d.e');

    expect(collection.status, LencoCollectionStatus.threeDsAuthRequired);
    expect(collection.authorizationUrl?.host, 'pay.lenco.co');
    expect(collection.cardDetails?.last4, '4444');
  });

  test('createCardCollection sends only an encrypted payload', () async {
    final key = (spec['GET /encryption-key'] as Map)['example'] as Map;
    final server = RecordingClient(
      (request) => jsonResponse(
        request.method == 'GET'
            // The documented key is truncated, so use a full-length modulus.
            ? ok({...key['data'] as Map, 'n': base64Url.encode(_modulus)})
            : ok(collectionJson(status: 'pending')),
      ),
    );
    await server.lenco().collections.createCardCollection(_payment);

    expect(server.requests, hasLength(2));
    expect(server.lastBody.keys, ['encryptedPayload']);
    expect(server.requests.last.body, isNot(contains('5555')));
  });

  test('typed fields hold the documented values', () async {
    LencoModel parse<T>(String endpoint, T Function(Map<String, dynamic>) f) {
      final example = (spec[endpoint] as Map)['example'] as Map;
      return f(example['data'] as Map<String, dynamic>) as LencoModel;
    }

    final collection =
        parse('GET /collections/{id}', LencoCollection.fromJson)
            as LencoCollection;
    expect(collection.status, LencoCollectionStatus.successful);
    expect(collection.type, LencoCollectionType.mobileMoney);
    expect(collection.amount, '10.00');
    expect(collection.fee, '0.25');
    expect(collection.initiatedAt, DateTime.utc(2024, 3, 12, 7, 6, 11, 562));
    expect(collection.settlement?.amountSettled, '9.75');
    expect(collection.settlement?.status, LencoSettlementStatus.settled);
    expect(collection.mobileMoneyDetails?.accountName, 'Beata Jean');

    final transfer =
        parse('GET /transfers/{id}', LencoTransfer.fromJson) as LencoTransfer;
    expect(transfer.status, LencoTransferStatus.successful);
    expect(transfer.creditAccount?.bank?.name, 'Absa Bank');
    expect(transfer.fee, '8.50');

    final account =
        parse('GET /accounts/{id}', LencoAccount.fromJson) as LencoAccount;
    expect(account.availableBalance, '0.00');
    expect(account.details?.tillNumber, '0000001');

    final transaction =
        parse('GET /transactions/{id}', LencoTransaction.fromJson)
            as LencoTransaction;
    expect(transaction.type, LencoTransactionType.debit);
    expect(transaction.balance, '997559.00');
    expect(transaction.datetime?.year, 2024);

    final settlement =
        parse('GET /settlements/{id}', LencoSettlement.fromJson)
            as LencoSettlement;
    expect(settlement.collection?.reference, 'ref-1');
  });
}

final _modulus = List<int>.generate(256, (i) => i.isEven ? 0xC3 : 0x5B);

void _expectBody(String sent, Map<String, dynamic> documented) {
  final body = sent.isEmpty
      ? const <String, dynamic>{}
      : jsonDecode(sent) as Map<String, dynamic>;
  expect(documented.keys, containsAll(body.keys), reason: 'unknown fields');

  documented.forEach((name, rules) {
    final field = rules as Map<String, dynamic>;
    if (field['required'] == true) expect(body, contains(name));
    if (!body.containsKey(name)) return;
    expect(
      body[name],
      field['type'] == 'number' ? isA<num>() : isA<String>(),
      reason: name,
    );
    if (field['enum'] case final List<dynamic> allowed) {
      expect(allowed, contains(body[name]), reason: name);
    }
  });
}

void _expectParsed(Object result, Map<String, dynamic> example) {
  final data = example['data'];
  if (result is LencoPage<LencoModel>) {
    expect(result.map((item) => item.raw), data);
    final meta = example['meta'] as Map<String, dynamic>?;
    if (meta != null) {
      expect(result.total, meta['total']);
      expect(result.perPage, meta['perPage']);
    }
  } else {
    final raw = {...(result as LencoModel).raw};
    if (example.containsKey('meta')) {
      expect(raw.remove('meta'), example['meta']);
    }
    expect(raw, data);
  }
}
