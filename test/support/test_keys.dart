import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:pointycastle/export.dart';

/// A throwaway RSA key pair that plays Lenco's side of card encryption.
class TestKeys {
  TestKeys() {
    final random = FortunaRandom()
      ..seed(
        KeyParameter(
          Uint8List.fromList([
            for (var i = 0; i < 32; i++) Random.secure().nextInt(256),
          ]),
        ),
      );
    final generator = RSAKeyGenerator()
      ..init(
        ParametersWithRandom(
          RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 12),
          random,
        ),
      );
    final pair = generator.generateKeyPair();
    _private = pair.privateKey;
    publicJson = {
      'kty': 'RSA',
      'use': 'enc',
      'n': _encode(pair.publicKey.modulus!),
      'e': 'AQAB',
      'kid': 'test-key-id',
    };
  }

  late final RSAPrivateKey _private;
  late final Map<String, dynamic> publicJson;

  LencoEncryptionKey get publicKey => LencoEncryptionKey.fromJson(publicJson);

  /// Decrypts a compact JWE. Throws if it was tampered with.
  ({Map<String, dynamic> header, Map<String, dynamic> payload}) decrypt(
    String jwe,
  ) {
    final parts = jwe.split('.');
    final [_, wrappedKey, nonce, text, tag] = parts.map(_decode).toList();
    final rsa = OAEPEncoding.withSHA256(RSAEngine())
      ..init(false, PrivateKeyParameter<RSAPrivateKey>(_private));
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(
          KeyParameter(rsa.process(wrappedKey)),
          128,
          nonce,
          ascii.encode(parts.first),
        ),
      );
    final plain = cipher.process(Uint8List.fromList([...text, ...tag]));
    Map<String, dynamic> json(List<int> bytes) =>
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    return (header: json(_decode(parts.first)), payload: json(plain));
  }

  static Uint8List _decode(String part) =>
      base64Url.decode(base64Url.normalize(part));

  static String _encode(BigInt value) {
    final hex = value.toRadixString(16);
    final padded = hex.length.isOdd ? '0$hex' : hex;
    return base64Url
        .encode([
          for (var i = 0; i < padded.length; i += 2)
            int.parse(padded.substring(i, i + 2), radix: 16),
        ])
        .replaceAll('=', '');
  }
}
