import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:lenco_flutter/src/exceptions/lenco_exception.dart';
import 'package:lenco_flutter/src/models/lenco_webhook_event.dart';

/// Checks that a webhook really came from Lenco.
///
/// For Dart servers and tests. Webhooks need your secret API key, so do not
/// verify them inside a released app.
class LencoWebhookVerifier {
  /// Creates a verifier for the account that owns [apiKey].
  LencoWebhookVerifier({required String apiKey})
    : _hmac = Hmac(
        sha512,
        utf8.encode('${sha256.convert(utf8.encode(apiKey))}'),
      );

  final Hmac _hmac;

  /// Whether [signature], from the `X-Lenco-Signature` header, matches [body].
  ///
  /// Pass the body exactly as received. Decoding and encoding it again can
  /// change it and break the signature.
  bool isValid({required String body, required String signature}) {
    final expected = '${_hmac.convert(utf8.encode(body))}';
    final actual = signature.trim().toLowerCase();
    if (actual.length != expected.length) return false;
    // Compare every character, so timing does not reveal the signature.
    var difference = 0;
    for (var i = 0; i < expected.length; i++) {
      difference |= expected.codeUnitAt(i) ^ actual.codeUnitAt(i);
    }
    return difference == 0;
  }

  /// Verifies and reads an event.
  ///
  /// Throws a [LencoAuthenticationException] if the signature is wrong and a
  /// [LencoParseException] if the body is not an event.
  LencoWebhookEvent parse({required String body, required String signature}) {
    if (!isValid(body: body, signature: signature)) {
      throw const LencoAuthenticationException(
        'The webhook signature does not match.',
      );
    }
    try {
      if (jsonDecode(body) case final Map<String, dynamic> json) {
        return LencoWebhookEvent.fromJson(json);
      }
    } on FormatException catch (error) {
      throw LencoParseException('The webhook is not JSON.', cause: error);
    }
    throw const LencoParseException('The webhook is not a JSON object.');
  }
}
