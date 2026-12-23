import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// Lenco's RSA public key, as a JSON Web Key.
class LencoEncryptionKey extends LencoModel {
  /// Reads a key from JSON.
  factory LencoEncryptionKey.fromJson(Map<String, dynamic> json) =>
      LencoEncryptionKey._(json, JsonReader(json, 'Encryption key'));

  LencoEncryptionKey._(super.json, JsonReader read)
    : modulus = read.string('n'),
      exponent = read.string('e'),
      keyId = read.string('kid');

  /// RSA modulus, base64url encoded (`n`).
  final String modulus;

  /// RSA public exponent, base64url encoded (`e`).
  final String exponent;

  /// Tells Lenco which private key to decrypt with (`kid`).
  final String keyId;
}
