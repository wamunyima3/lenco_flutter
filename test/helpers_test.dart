import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';

import 'support/recording_client.dart';

void main() {
  test('phone numbers are sent in the documented local format', () {
    for (final input in [
      '0961111111',
      '+260 96 111 1111',
      '260961111111',
      '00260961111111',
      '961111111',
    ]) {
      expect(LencoPhone.normalize(input), '0961111111', reason: input);
      expect(LencoPhone.isValid(input), isTrue);
    }
    expect(LencoPhone.normalize('+265881111111', country: 'mw'), '0881111111');
    expect(LencoPhone.normalize('12345'), '12345');
    expect(LencoPhone.isValid('12345'), isFalse);
    expect(LencoPhone.normalize('0800000000', country: 'ng'), '0800000000');
  });

  test("operators are detected for Lenco's test numbers", () {
    expect(MobileMoneyOperator.detect('0961111111'), MobileMoneyOperator.mtn);
    expect(
      MobileMoneyOperator.detect('+260971111111'),
      MobileMoneyOperator.airtel,
    );
    expect(
      MobileMoneyOperator.detect('0750000000'),
      MobileMoneyOperator.zamtel,
    );
    expect(
      MobileMoneyOperator.detect('0881111111', country: 'mw'),
      MobileMoneyOperator.tnm,
    );
    expect(
      MobileMoneyOperator.detect('0991111111', country: 'mw'),
      MobileMoneyOperator.airtel,
    );
    expect(MobileMoneyOperator.detect('0111111111'), isNull);
    expect(MobileMoneyOperator.detect(''), isNull);
  });

  test('bad values are rejected before anything is sent', () async {
    final server = RecordingClient.json(ok(collectionJson()));
    final lenco = server.lenco();
    Future<void> collect({num amount = 1, String reference = 'r'}) =>
        lenco.collections.createMobileMoneyCollection(
          amount: amount,
          reference: reference,
          phone: '0961111111',
          operator: MobileMoneyOperator.mtn,
        );

    for (final amount in [0, -1, 1.005, double.nan, double.infinity]) {
      await expectLater(collect(amount: amount), throwsArgumentError);
    }
    for (final reference in ['', 'a b', 'a/b', 'ü']) {
      await expectLater(collect(reference: reference), throwsArgumentError);
    }
    await expectLater(lenco.accounts.getAccountById(' '), throwsArgumentError);
    expect(
      () => lenco.transfers.transferToBankAccount(
        accountId: 'a',
        amount: 1,
        reference: 'r',
        accountNumber: '1',
      ),
      throwsArgumentError,
    );
    expect(server.requests, isEmpty);
  });

  test('floating point noise is removed from amounts', () async {
    final server = RecordingClient.json(ok(collectionJson()));
    await server.lenco().collections.createMobileMoneyCollection(
      amount: 0.1 + 0.2,
      reference: 'r',
      phone: '0961111111',
      operator: MobileMoneyOperator.mtn,
    );
    expect(server.lastBody['amount'], 0.3);
  });

  test('path values are escaped', () async {
    final server = RecordingClient.json(ok(collectionJson()));
    await server.lenco().collections.getCollectionStatus('a/../b?c');
    expect(server.requests.single.url.path, endsWith('/status/a%2F..%2Fb%3Fc'));
  });

  test('references are valid and unique', () {
    final references = {
      for (var i = 0; i < 1000; i++) LencoReference.generate('order'),
    };
    expect(references, hasLength(1000));
    expect(references.first, matches(r'^order-[a-z0-9]+-[a-z0-9]{12}$'));
  });

  test('card numbers are checked and never printed', () {
    expect(LencoCard.isValidNumber('4622 9431 2701 3705'), isTrue);
    expect(LencoCard.isValidNumber('4622 9431 2701 3747'), isTrue);
    expect(LencoCard.isValidNumber('5555 5555 5555 4444'), isTrue);
    expect(LencoCard.isValidNumber('5555 5555 5555 4445'), isFalse);
    expect(LencoCard.isValidNumber('0'), isFalse);

    const card = LencoCard(
      number: '5555 5555 5555 4444',
      expiryMonth: 1,
      expiryYear: 30,
      cvv: '123',
    );
    expect(card.toJson(), {
      'number': '5555555555554444',
      'expiryMonth': '01',
      'expiryYear': '2030',
      'cvv': '123',
    });
    expect('$card', isNot(contains('5555')));
  });

  test('LencoPage.all reads every page', () async {
    final all = LencoPage.all(
      (page) async => LencoPage(
        [page * 10, page * 10 + 1],
        meta: {'currentPage': page, 'pageCount': 3, 'total': 6, 'perPage': 2},
      ),
    );
    expect(await all.toList(), [10, 11, 20, 21, 30, 31]);
  });

  test('models compare by value and print without personal details', () {
    final a = LencoCollection.fromJson(collectionJson());
    final b = LencoCollection.fromJson(collectionJson());
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(LencoCollection.fromJson(collectionJson(status: 'failed'))),
    );
    expect(a.toJson(), collectionJson());
    expect(
      '${LencoMobileMoneyDetails.fromJson(const {'phone': '0961111111'})}',
      '{"phone":"***"}',
    );
  });
}
