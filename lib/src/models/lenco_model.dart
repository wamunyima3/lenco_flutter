import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:lenco_flutter/src/utils/log_redactor.dart';
import 'package:meta/meta.dart';

/// Base class of everything Lenco returns.
@immutable
abstract class LencoModel {
  /// Keeps the JSON the model was read from.
  LencoModel(Map<String, dynamic> json) : raw = Map.unmodifiable(json);

  static const _equality = DeepCollectionEquality();

  /// The JSON exactly as Lenco sent it, including fields the SDK does not
  /// know yet.
  final Map<String, dynamic> raw;

  /// Returns a copy of [raw].
  Map<String, dynamic> toJson() => Map.of(raw);

  @override
  bool operator ==(Object other) =>
      other is LencoModel &&
      other.runtimeType == runtimeType &&
      _equality.equals(other.raw, raw);

  @override
  int get hashCode => Object.hash(runtimeType, _equality.hash(raw));

  /// Safe to log: personal details are redacted.
  @override
  String toString() => jsonEncode(LogRedactor.redact(raw));
}
