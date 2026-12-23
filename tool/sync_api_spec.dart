// Snapshots Lenco's published v2 reference into test/fixtures/lenco_v2_spec.json.
//
//   dart run tool/sync_api_spec.dart           update the snapshot
//   dart run tool/sync_api_spec.dart --check   exit 1 if Lenco's docs changed
//
// The contract tests compare every SDK request and model with this snapshot.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const _index = 'https://lenco-api.readme.io/v2.0/llms.txt';
const _snapshot = 'test/fixtures/lenco_v2_spec.json';

Future<void> main(List<String> args) async {
  final client = http.Client();
  try {
    final index = await _fetch(client, _index);
    final urls = RegExp(
      r'https://[^)\s]+\.md',
    ).allMatches(index).map((m) => m[0]!).toSet();
    final pages = await Future.wait(urls.map((url) => _fetch(client, url)));

    final endpoints = <String, Object?>{};
    for (final page in pages) {
      endpoints.addAll(_endpoints(page));
    }
    if (endpoints.length < 20) {
      stderr.writeln('Only ${endpoints.length} endpoints found; docs moved?');
      exitCode = 2;
      return;
    }
    final sorted = {
      for (final key in endpoints.keys.toList()..sort()) key: endpoints[key],
    };
    final output = '${const JsonEncoder.withIndent('  ').convert(sorted)}\n';

    final file = File(_snapshot);
    if (!args.contains('--check')) {
      file.writeAsStringSync(output);
      stdout.writeln('Wrote ${sorted.length} endpoints to $_snapshot');
    } else if (file.readAsStringSync() != output) {
      stderr.writeln(
        "Lenco's v2 docs changed. Run `dart run tool/sync_api_spec.dart`, "
        'then update the SDK until `flutter test` passes.',
      );
      exitCode = 1;
    } else {
      stdout.writeln('No drift across ${sorted.length} endpoints.');
    }
  } finally {
    client.close();
  }
}

Future<String> _fetch(http.Client client, String url) async {
  final response = await client
      .get(Uri.parse(url))
      .timeout(const Duration(seconds: 30));
  if (response.statusCode != 200) {
    throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
  }
  return utf8.decode(response.bodyBytes);
}

Map<String, Object?> _endpoints(String page) {
  final match = RegExp(
    r'# OpenAPI definition\s*```json\n(.*)\n```',
    dotAll: true,
  ).firstMatch(page);
  if (match == null) return const {};

  final spec = jsonDecode(match[1]!) as Map<String, dynamic>;
  final result = <String, Object?>{};
  (spec['paths'] as Map<String, dynamic>).forEach((path, operations) {
    (operations as Map<String, dynamic>).forEach((method, value) {
      final operation = value as Map<String, dynamic>;
      result['${method.toUpperCase()} $path'] = {
        'query': _query(operation),
        'body': _body(operation),
        'example': _example(operation),
      };
    });
  });
  return result;
}

List<String> _query(Map<String, dynamic> operation) => [
  for (final parameter in operation['parameters'] as List? ?? const [])
    if ((parameter as Map)['in'] == 'query') parameter['name'] as String,
]..sort();

Map<String, Object?> _body(Map<String, dynamic> operation) {
  final schema =
      _dig(operation, ['requestBody', 'content', 'application/json', 'schema'])
          as Map?;
  final required = schema?['required'] as List? ?? const [];
  final properties = schema?['properties'] as Map? ?? const {};
  return {
    for (final MapEntry(:key, :value) in properties.entries)
      key as String: {
        'type': (value as Map)['type'],
        'required': required.contains(key),
        if (value['enum'] != null) 'enum': value['enum'],
      },
  };
}

Object? _example(Map<String, dynamic> operation) {
  final examples =
      _dig(operation, [
            'responses',
            '200',
            'content',
            'application/json',
            'examples',
          ])
          as Map?;
  final raw = (examples?.values.firstOrNull as Map?)?['value'] as String?;
  if (raw == null) return null;
  // Some published examples have trailing commas.
  return jsonDecode(
    raw.replaceAllMapped(RegExp(r',(\s*[}\]])'), (m) => m[1]!),
  );
}

Object? _dig(Map<String, dynamic> root, List<String> path) {
  Object? node = root;
  for (final key in path) {
    if (node is! Map) return null;
    node = node[key];
  }
  return node;
}
