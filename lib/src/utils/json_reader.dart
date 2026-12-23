import 'package:lenco_flutter/src/exceptions/lenco_exception.dart';

/// An enum whose values have a fixed spelling in Lenco's JSON.
abstract interface class WireEnum {
  /// The spelling Lenco uses.
  String get value;
}

/// Reads typed fields out of a JSON object.
class JsonReader {
  /// Reads from [_json]. [_model] names the type in error messages.
  const JsonReader(this._json, this._model);

  final Map<String, dynamic> _json;
  final String _model;

  /// A field that must be present.
  String string(String key) =>
      stringOrNull(key) ??
      (throw LencoParseException('$_model has no "$key".', response: _json));

  /// A field that may be missing. Numbers are accepted and converted.
  String? stringOrNull(String key) => switch (_json[key]) {
    final String value => value,
    final num value => '$value',
    _ => null,
  };

  /// A whole number, or [fallback] when missing.
  int integer(String key, {required int fallback}) => switch (_json[key]) {
    final num value => value.toInt(),
    final String value => int.tryParse(value) ?? fallback,
    _ => fallback,
  };

  /// An ISO 8601 date.
  DateTime? date(String key) => DateTime.tryParse(stringOrNull(key) ?? '');

  /// A nested object.
  T? object<T>(String key, T Function(Map<String, dynamic>) parse) =>
      switch (_json[key]) {
        final Map<String, dynamic> value => parse(value),
        _ => null,
      };

  /// One of [values], or [unknown] for a value this SDK does not know.
  T wireEnum<T extends WireEnum>(
    String key,
    List<T> values, {
    required T unknown,
  }) {
    final value = stringOrNull(key);
    return values.firstWhere((v) => v.value == value, orElse: () => unknown);
  }
}
