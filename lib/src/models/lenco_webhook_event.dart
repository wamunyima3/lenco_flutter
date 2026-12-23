import 'package:lenco_flutter/src/models/lenco_collection.dart';
import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/models/lenco_transaction.dart';
import 'package:lenco_flutter/src/models/lenco_transfer.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// Something Lenco told your webhook about.
class LencoWebhookEvent extends LencoModel {
  /// Reads an event from JSON.
  factory LencoWebhookEvent.fromJson(Map<String, dynamic> json) =>
      LencoWebhookEvent._(json, JsonReader(json, 'Webhook event'));

  LencoWebhookEvent._(super.json, JsonReader read)
    : event = read.string('event'),
      data = read.object('data', (data) => data) ?? const {};

  /// Event name, such as `collection.successful`.
  final String event;

  /// The event's untyped payload.
  final Map<String, dynamic> data;

  /// The collection, for `collection.*` events.
  LencoCollection? get collection =>
      _dataIf('collection.', LencoCollection.fromJson);

  /// The transfer, for `transfer.*` events.
  LencoTransfer? get transfer => _dataIf('transfer.', LencoTransfer.fromJson);

  /// The transaction, for `transaction.*` events.
  LencoTransaction? get transaction =>
      _dataIf('transaction.', LencoTransaction.fromJson);

  T? _dataIf<T>(String prefix, T Function(Map<String, dynamic>) parse) =>
      event.startsWith(prefix) ? parse(data) : null;
}
