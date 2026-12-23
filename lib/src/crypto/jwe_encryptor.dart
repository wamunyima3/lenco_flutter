import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart' show SecretKeyData;
import 'package:cryptography/dart.dart' show DartAesGcm;
import 'package:lenco_flutter/src/models/lenco_encryption_key.dart';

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

    final sealed = DartAesGcm.with256bits().encryptSync(
      utf8.encode(jsonEncode(payload)),
      secretKeyData: SecretKeyData(contentKey),
      nonce: nonce,
      aad: ascii.encode(header),
    );

    return [
      header,
      _encode(_wrap(contentKey)),
      _encode(nonce),
      _encode(sealed.cipherText),
      _encode(sealed.mac.bytes),
    ].join('.');
  }

  /// RSAES-OAEP encryption with SHA-256 and an empty label, as in RFC 8017
  /// section 7.1.1. The names follow the RFC.
  Uint8List _wrap(Uint8List message) {
    final n = _integer(key.modulus);
    final k = (n.bitLength + 7) ~/ 8;
    final lHash = sha256.convert(const []).bytes;
    final padding = k - message.length - 2 * lHash.length - 2;
    if (padding < 0) {
      throw ArgumentError.value(k * 8, 'key', 'RSA key is too short');
    }
    final db = [...lHash, ...Uint8List(padding), 1, ...message];
    final seed = _randomBytes(lHash.length);
    final maskedDb = _xor(db, _mgf1(seed, db.length));
    final maskedSeed = _xor(seed, _mgf1(maskedDb, seed.length));

    var c = _fromBytes([
      0,
      ...maskedSeed,
      ...maskedDb,
    ]).modPow(_integer(key.exponent), n);
    final result = Uint8List(k);
    for (var i = k - 1; i >= 0; i--) {
      result[i] = (c & _byteMask).toInt();
      c >>= 8;
    }
    return result;
  }

  static final _byteMask = BigInt.from(0xff);

  /// The mask generation function from RFC 8017 appendix B.2.1.
  static List<int> _mgf1(List<int> seed, int length) => [
    for (var i = 0; i * 32 < length; i++)
      ...sha256.convert([
        ...seed,
        ...(ByteData(4)..setUint32(0, i)).buffer.asUint8List(),
      ]).bytes,
  ].sublist(0, length);

  static List<int> _xor(List<int> a, List<int> b) => [
    for (var i = 0; i < a.length; i++) a[i] ^ b[i],
  ];

  static BigInt _integer(String base64) =>
      _fromBytes(base64Url.decode(base64Url.normalize(base64)));

  static BigInt _fromBytes(List<int> bytes) => bytes.fold(
    BigInt.zero,
    (value, byte) => (value << 8) | BigInt.from(byte),
  );

  static String _encode(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList([
      for (var i = 0; i < length; i++) random.nextInt(256),
    ]);
  }
}
