import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:lenco_flutter/src/models/lenco_encryption_key.dart';
import 'package:pointycastle/export.dart';

/// Encrypts card payments as Lenco requires.
///
/// Produces a compact JWE using RSA-OAEP-256 for the key and A256GCM for the
/// content. See https://lenco-api.readme.io/v2.0/reference/encryption.
class JweEncryptor {
  /// Creates an encryptor for [key].
  const JweEncryptor(this.key);

  /// Lenco's public key.
  final LencoEncryptionKey key;

  /// Encrypts [payload].
  String encrypt(Map<String, Object?> payload) {
    final header = _encode(
      utf8.encode(
        jsonEncode({
          'alg': 'RSA-OAEP-256',
          'enc': 'A256GCM',
          'cty': 'application/json',
          'kid': key.keyId,
        }),
      ),
    );
    final contentKey = _randomBytes(32);
    final nonce = _randomBytes(12);

    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(
          KeyParameter(contentKey),
          _tagLength * 8,
          nonce,
          ascii.encode(header),
        ),
      );
    final sealed = cipher.process(utf8.encode(jsonEncode(payload)));
    final split = sealed.length - _tagLength;

    return [
      header,
      _encode(_wrap(contentKey)),
      _encode(nonce),
      _encode(sealed.sublist(0, split)),
      _encode(sealed.sublist(split)),
    ].join('.');
  }

  static const _tagLength = 16;

  Uint8List _wrap(Uint8List contentKey) {
    final random = FortunaRandom()..seed(KeyParameter(_randomBytes(32)));
    final rsa = OAEPEncoding.withSHA256(RSAEngine())
      ..init(
        true,
        ParametersWithRandom(
          PublicKeyParameter<RSAPublicKey>(
            RSAPublicKey(_integer(key.modulus), _integer(key.exponent)),
          ),
          random,
        ),
      );
    return rsa.process(contentKey);
  }

  static BigInt _integer(String base64) => base64Url
      .decode(base64Url.normalize(base64))
      .fold(BigInt.zero, (value, byte) => (value << 8) | BigInt.from(byte));

  static String _encode(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList([
      for (var i = 0; i < length; i++) random.nextInt(256),
    ]);
  }
}
