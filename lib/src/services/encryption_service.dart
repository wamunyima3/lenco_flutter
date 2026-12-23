import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/models/lenco_encryption_key.dart';

/// Fetches the public key used to encrypt card payments.
class LencoEncryptionService {
  /// Creates the service.
  const LencoEncryptionService(this._http);

  final LencoHttpClient _http;

  /// Gets the current key. Lenco can change it at any time, so do not store it.
  Future<LencoEncryptionKey> getEncryptionKey() async {
    final response = await _http.get('encryption-key');
    return response.object(LencoEncryptionKey.fromJson);
  }
}
