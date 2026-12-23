import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Rules a linter cannot check. They keep the UI optional and the code flat.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
  Iterable<File> core() => files.where(
    (file) =>
        !file.path.contains('/ui/') &&
        !file.path.endsWith('lenco_flutter_ui.dart'),
  );

  test('the core never depends on Flutter or the checkout UI', () {
    for (final file in core()) {
      final code = file.readAsStringSync();
      expect(code, isNot(contains("'package:flutter/")), reason: file.path);
      expect(code, isNot(contains('lenco_flutter/src/ui/')), reason: file.path);
    }
  });

  test('the core runs on the web', () {
    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains("import 'dart:io'")),
        reason: file.path,
      );
    }
  });

  test('nothing prints. Logs go through the redacted logger', () {
    final printing = RegExp(
      r'^(?!\s*///).*\b(print|debugPrint)\(',
      multiLine: true,
    );
    for (final file in files) {
      expect(
        printing.hasMatch(file.readAsStringSync()),
        isFalse,
        reason: file.path,
      );
    }
  });

  test('files stay small enough to review', () {
    for (final file in files) {
      final lines = file.readAsLinesSync().length;
      expect(lines, lessThan(420), reason: file.path);
    }
  });
}
