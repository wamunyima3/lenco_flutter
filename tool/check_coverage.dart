import 'dart:io';

/// Fails if tests cover less than the given share of lines.
///
///     flutter test --coverage && dart run tool/check_coverage.dart 90
void main(List<String> arguments) {
  final floor = double.parse(arguments.single);
  final lines = File('coverage/lcov.info').readAsLinesSync();
  int sum(String prefix) => lines
      .where((line) => line.startsWith(prefix))
      .fold(0, (total, line) => total + int.parse(line.split(':').last));

  final percent = 100 * sum('LH:') / sum('LF:');
  stdout.writeln('Coverage: ${percent.toStringAsFixed(1)}% (floor: $floor%)');
  if (percent < floor) exitCode = 1;
}
