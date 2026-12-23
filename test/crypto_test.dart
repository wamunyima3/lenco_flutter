import 'package:flutter_test/flutter_test.dart';
import 'package:lenco_flutter/lenco_flutter.dart';

import 'support/test_keys.dart';

void main() {
  group('card encryption', () {
    final keys = TestKeys();

    test('Lenco can decrypt what the SDK sends', () {
      final payload = {'reference': 'ref-1', 'name': 'Chanda Mwansa ✓'};
      final result = keys.decrypt(
        JweEncryptor(keys.publicKey).encrypt(payload),
      );
      expect(result.payload, payload);
      expect(result.header, {
        'alg': 'RSA-OAEP-256',
        'enc': 'A256GCM',
        'cty': 'application/json',
        'kid': 'test-key-id',
      });
    });

    test('payloads of every length around a cipher block survive', () {
      for (var length = 0; length < 40; length++) {
        final payload = {'a': 'é' * length};
        final jwe = JweEncryptor(keys.publicKey).encrypt(payload);
        expect(keys.decrypt(jwe).payload, payload);
      }
    });

    test('refuses a key that is too short to be safe', () {
      final key = LencoEncryptionKey.fromJson(const {
        'n': 'AQAB',
        'e': 'AQAB',
        'kid': 'short',
      });
      expect(() => JweEncryptor(key).encrypt(const {}), throwsArgumentError);
    });

    test('the same payload never encrypts to the same text', () {
      final encryptor = JweEncryptor(keys.publicKey);
      expect(encryptor.encrypt({'a': 1}), isNot(encryptor.encrypt({'a': 1})));
    });
  });

  group('webhooks', () {
    // Signature computed with Node, following Lenco's documented sample.
    const body =
        '{"event":"transaction.credit","data":{"id":"t1","amount":"5.00",'
        '"currency":"ZMW","type":"credit"}}';
    const signature =
        'ee01728be81cc07bbf2daba8e1f9e3a896da9b0b3fb6224caa51d5048e87e30c'
        'e55e8cef8ff3653cf3fc97eb5c9027914e96a2e2cf095e90b7e24ac8fcf4338c';
    final verifier = LencoWebhookVerifier(apiKey: 'test-api-token');

    test('accepts and reads a genuine event', () {
      final event = verifier.parse(body: body, signature: signature);
      expect(event.event, 'transaction.credit');
      expect(event.transaction?.amount, '5.00');
      expect(event.collection, isNull);
      expect(event.transfer, isNull);
    });

    test('rejects a changed body, a changed signature and a wrong key', () {
      final other = LencoWebhookVerifier(apiKey: 'other');
      expect(verifier.isValid(body: '$body ', signature: signature), isFalse);
      expect(verifier.isValid(body: body, signature: ''), isFalse);
      expect(
        verifier.isValid(body: body, signature: signature.replaceAll('a', 'b')),
        isFalse,
      );
      expect(
        () => other.parse(body: body, signature: signature),
        throwsA(isA<LencoAuthenticationException>()),
      );
    });
  });
}
