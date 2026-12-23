import 'package:http/http.dart' as http;
import 'package:lenco_flutter/src/client/lenco_config.dart';
import 'package:lenco_flutter/src/client/lenco_http_client.dart';
import 'package:lenco_flutter/src/services/accounts_service.dart';
import 'package:lenco_flutter/src/services/banks_service.dart';
import 'package:lenco_flutter/src/services/collections_service.dart';
import 'package:lenco_flutter/src/services/encryption_service.dart';
import 'package:lenco_flutter/src/services/resolve_service.dart';
import 'package:lenco_flutter/src/services/settlements_service.dart';
import 'package:lenco_flutter/src/services/transactions_service.dart';
import 'package:lenco_flutter/src/services/transfer_recipients_service.dart';
import 'package:lenco_flutter/src/services/transfers_service.dart';

/// Entry point to the Lenco API.
///
/// ```dart
/// final lenco = LencoClient.sandbox(apiKey: apiKey);
///
/// final payment = await lenco.collections.createMobileMoneyCollection(
///   amount: 50,
///   reference: LencoReference.generate('order'),
///   phone: '0961111111',
///   operator: MobileMoneyOperator.mtn,
/// );
/// ```
class LencoClient {
  /// Creates a client.
  ///
  /// Pass an [httpClient] to add your own logging, metrics or test responses.
  /// You stay responsible for closing it.
  LencoClient({required LencoConfig config, http.Client? httpClient})
    : this._(LencoHttpClient(config, client: httpClient));

  /// Connects to Lenco's live environment. Requests move real money.
  LencoClient.production({required String apiKey})
    : this(config: LencoConfig(apiKey: apiKey));

  /// Connects to Lenco's sandbox.
  LencoClient.sandbox({required String apiKey})
    : this(
        config: LencoConfig(apiKey: apiKey, baseUrl: LencoConfig.sandboxUrl),
      );

  /// Connects to your own backend, which adds the API key and forwards to
  /// Lenco. Recommended for released apps.
  LencoClient.proxy({required String baseUrl, LencoHeadersProvider? headers})
    : this(
        config: LencoConfig.proxy(baseUrl: baseUrl, headers: headers),
      );

  LencoClient._(this.rest);

  /// Sends requests to endpoints the SDK does not cover yet.
  final LencoHttpClient rest;

  /// Your accounts and balances.
  late final accounts = LencoAccountsService(rest);

  /// Banks and their ids.
  late final banks = LencoBanksService(rest);

  /// Payments from customers.
  late final collections = LencoCollectionsService(rest, encryption);

  /// The public key for encrypting card payments.
  late final encryption = LencoEncryptionService(rest);

  /// Account name lookups.
  late final resolve = LencoResolveService(rest);

  /// Payouts of collections to your account.
  late final settlements = LencoSettlementsService(rest);

  /// Account history.
  late final transactions = LencoTransactionsService(rest);

  /// Saved recipients.
  late final transferRecipients = LencoTransferRecipientsService(rest);

  /// Money you send.
  late final transfers = LencoTransfersService(rest);

  /// Releases open connections.
  ///
  /// Safe to call at any time: the next request opens a new connection.
  void close() => rest.close();
}
