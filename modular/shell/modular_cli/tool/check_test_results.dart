// Guards `dart test --reporter=json` output against zero tests, skips, and
// failures. Dependency-free so it can run from any package directory.
//
// Usage:
//
//   dart path/to/check_test_results.dart <test-events.jsonl>

import 'dart:convert';
import 'dart:io';

/// Counts executed visible tests from `dart test --reporter=json` output.
///
/// Throws [FormatException] when the stream is malformed, lacks a successful
/// completion event, executed zero visible tests, or contains skips/failures.
int countExecutedTests(Iterable<String> lines) {
  var passed = 0;
  var skipped = 0;
  var failed = 0;
  var completedSuccessfully = false;
  for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final Object? event;
    try {
      event = jsonDecode(line);
    } on FormatException catch (error) {
      throw FormatException('Test output contains a non-JSON line: ${error.message}');
    }
    if (event is! Map<String, dynamic>) {
      throw const FormatException('Test output contains a non-object JSON event.');
    }
    if (event['type'] == 'testDone' && event['hidden'] != true) {
      if (event['skipped'] == true) {
        skipped++;
      } else if (event['result'] == 'success') {
        passed++;
      } else {
        failed++;
      }
    } else if (event['type'] == 'done') {
      completedSuccessfully = event['success'] == true;
    }
  }

  if (!completedSuccessfully) {
    throw const FormatException('Test output has no successful completion event.');
  }
  if (passed == 0) {
    throw const FormatException('Test run executed zero visible tests.');
  }
  if (skipped > 0 || failed > 0) {
    throw FormatException('Test run includes $skipped skips and $failed failures.');
  }
  return passed;
}

void main(List<String> arguments) {
  if (arguments.length != 1) {
    stderr.writeln('Usage: dart check_test_results.dart <test-events.jsonl>');
    exitCode = 64;
    return;
  }
  final file = File(arguments.single);
  if (!file.existsSync()) {
    stderr.writeln('Test result guard failed: file not found: ${file.path}');
    exitCode = 1;
    return;
  }
  try {
    final count = countExecutedTests(file.readAsLinesSync());
    stdout.writeln('Tests executed: $count passed, 0 skipped.');
  } on FormatException catch (error) {
    stderr.writeln('Test result guard failed: ${error.message}');
    exitCode = 1;
  }
}
