// Checks the line coverage of a Flutter test run.
//
// The script reads the `lcov.info` file that `flutter test --coverage` writes
// and fails when the covered lines fall below the threshold. It is the gate
// of the CI pipeline: a drop in the coverage of the redaction, the backup or
// the probe engine must not pass unnoticed.
//
// Usage: dart run tool/check_coverage.dart --min 70
import 'dart:io';

/// The coverage file `flutter test --coverage` writes.
const String coverageFile = 'coverage/lcov.info';

Future<void> main(List<String> arguments) async {
  final minimum = _readMinimum(arguments);
  final file = File(coverageFile);

  if (!file.existsSync()) {
    stderr.writeln(
      'check_coverage: $coverageFile does not exist. '
      'Run `flutter test --coverage` first.',
    );
    exit(2);
  }

  final summary = _summarize(file.readAsLinesSync());
  final percent = summary.percent;

  stdout.writeln(
    'check_coverage: ${summary.covered} of ${summary.found} lines covered '
    '(${percent.toStringAsFixed(2)}%), gate is $minimum%. '
    'The generated files are not counted.',
  );

  if (summary.found == 0) {
    stderr.writeln('check_coverage: no coverage data was found.');
    exit(2);
  }

  if (percent < minimum) {
    stderr.writeln(
      'check_coverage: the coverage $percent% is below the gate of $minimum%.',
    );
    exit(1);
  }
}

/// Reads the `--min` value from the arguments.
int _readMinimum(List<String> arguments) {
  for (var index = 0; index < arguments.length; index++) {
    final argument = arguments[index];
    if (argument == '--min' && index + 1 < arguments.length) {
      final value = int.tryParse(arguments[index + 1]);
      if (value != null) return value;
    }
    if (argument.startsWith('--min=')) {
      final value = int.tryParse(argument.substring('--min='.length));
      if (value != null) return value;
    }
  }
  return 70;
}

/// The number of covered and of found lines.
class _CoverageSummary {
  const _CoverageSummary({required this.covered, required this.found});

  final int covered;
  final int found;

  double get percent => found == 0 ? 0 : covered * 100 / found;
}

/// Reads the `LF` and `LH` counters of every source file.
_CoverageSummary _summarize(List<String> lines) {
  var covered = 0;
  var found = 0;
  var inRecord = false;
  var generated = false;

  for (final line in lines) {
    if (line == 'end_of_record') {
      inRecord = false;
      generated = false;
      continue;
    }
    if (line.startsWith('SF:')) {
      inRecord = true;
      // The generated files are not written by hand: the Drift runtime
      // generates thousands of lines that no test can reach, and counting
      // them would make the gate a measure of the code generator instead of
      // a measure of the app.
      generated = line.endsWith('.g.dart');
      continue;
    }
    if (!inRecord || generated) continue;
    if (line.startsWith('LF:')) {
      found += int.tryParse(line.substring(3).trim()) ?? 0;
    } else if (line.startsWith('LH:')) {
      covered += int.tryParse(line.substring(3).trim()) ?? 0;
    }
  }

  return _CoverageSummary(covered: covered, found: found);
}
