import 'package:lenco_flutter/src/models/lenco_model.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// A bank or other financial institution.
class LencoBank extends LencoModel {
  /// Reads a bank from JSON.
  factory LencoBank.fromJson(Map<String, dynamic> json) =>
      LencoBank._(json, JsonReader(json, 'Bank'));

  LencoBank._(super.json, JsonReader read)
    : id = read.string('id'),
      name = read.string('name'),
      country = read.stringOrNull('country');

  /// Pass this as `bankId` in transfers and lookups.
  final String id;

  /// Display name.
  final String name;

  /// Two-letter country code in lower case, such as `zm`.
  final String? country;
}
