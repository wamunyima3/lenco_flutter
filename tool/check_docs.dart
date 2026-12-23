import 'dart:io';

/// Compiles every Dart snippet in the documentation, so examples cannot rot.
///
///     dart run tool/check_docs.dart
Future<void> main() async {
  final docs = [
    for (final path in ['README.md', 'QUICK_REFERENCE.md']) File(path),
    ...Directory('doc').listSync().whereType<File>(),
  ].where((file) => file.path.endsWith('.md'));

  final code = StringBuffer(_context);
  var count = 0;
  for (final doc in docs) {
    final snippets = RegExp(
      r'^```dart\n(.*?)^```',
      multiLine: true,
      dotAll: true,
    ).allMatches(doc.readAsStringSync());
    for (final snippet in snippets) {
      final body = snippet[1]!.replaceAll(
        RegExp(r'^import .*\n', multiLine: true),
        '',
      );
      code.writeln(
        '// ${doc.path}\nFuture<void> snippet${++count}() async {\n$body}\n',
      );
    }
  }

  final file = File('tool/doc_snippets.tmp.dart')
    ..writeAsStringSync('${'$code'.trimRight()}\n');
  try {
    final result = await Process.run('dart', ['analyze', file.path]);
    stdout.write(result.stdout);
    stderr.write(result.stderr);
    if (result.exitCode == 0) stdout.writeln('$count snippets compile.');
    exitCode = result.exitCode;
  } finally {
    file.deleteSync();
  }
}

/// What the snippets take for granted.
const _context = '''
// ignore_for_file: avoid_print, unused_local_variable, unused_element
// ignore_for_file: public_member_api_docs, unnecessary_lambdas
// ignore_for_file: avoid_redundant_argument_values, unawaited_futures
// ignore_for_file: cascade_invocations, unused_import, discarded_futures
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:lenco_flutter/lenco_flutter.dart';
import 'package:lenco_flutter/lenco_flutter_ui.dart';

late LencoClient lenco;
late LencoCheckoutController checkout;
late String apiKey, accountId, reference, savedReference, body, signature;
Future<String> sessionToken() async => '';
Future<void> fulfil(String reference) async {}
void openInBrowser(Uri url) {}
void save(String reference) {}

''';
