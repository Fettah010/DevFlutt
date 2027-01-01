import 'dart:io';

import 'package:test/test.dart';

void main() {
  group('modular_core source policy', () {
    final dartFiles =
        Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

    test('contains Dart source files', () {
      expect(dartFiles, isNotEmpty);
    });

    test('imports only package-relative files (no dependencies, Flutter, or I/O)', () {
      final directive = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);
      final offenders = <String>[];
      for (final file in dartFiles) {
        for (final match in directive.allMatches(file.readAsStringSync())) {
          final uri = match.group(1)!;
          if (uri.startsWith('dart:') || uri.startsWith('package:')) {
            offenders.add('${file.path}: $uri');
          }
        }
      }

      expect(
        offenders,
        isEmpty,
        reason: 'modular_core must stay free of package and dart: imports: $offenders',
      );
    });
  });
}
