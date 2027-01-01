import 'dart:io';

import 'package:test/test.dart';

import '../../../tool/check_core_dependencies.dart';

Directory _fixture({
  String pubspec = 'name: modular_core\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
  String source = 'int one() => 1;\n',
}) {
  final root = Directory.systemTemp.createTempSync('modular_core_policy_');
  addTearDown(() => root.deleteSync(recursive: true));
  File('${root.path}/pubspec.yaml').writeAsStringSync(pubspec);
  Directory('${root.path}/lib').createSync(recursive: true);
  File('${root.path}/lib/modular_core.dart').writeAsStringSync(source);
  return root;
}

void main() {
  group('modular_core dependency policy', () {
    test('accepts the real package', () {
      expect(checkCoreDependencies('../../core/modular_core'), isEmpty);
    });

    test('accepts a pure package with relative imports and dev tooling', () {
      final fixture = _fixture(
        pubspec:
            'name: modular_core\n'
            'dev_dependencies:\n'
            '  lints: ^6.0.0\n'
            '  test: ^1.25.0\n',
        source: "import 'src/result.dart';\nexport 'src/result.dart';\n",
      );

      expect(checkCoreDependencies(fixture.path), isEmpty);
    });

    test('rejects runtime dependencies', () {
      final fixture = _fixture(pubspec: 'name: modular_core\ndependencies:\n  yaml: ^3.1.4\n');

      final problems = checkCoreDependencies(fixture.path);
      expect(problems, hasLength(1));
      expect(problems.single, contains('no runtime dependencies'));
      expect(problems.single, contains('yaml'));
    });

    test('rejects a Flutter dev dependency', () {
      final fixture = _fixture(
        pubspec:
            'name: modular_core\n'
            'dev_dependencies:\n'
            '  flutter:\n'
            '    sdk: flutter\n',
      );

      final problems = checkCoreDependencies(fixture.path);
      expect(problems, contains(contains('must not depend on Flutter')));
    });

    test('rejects dart:io, Flutter, and package imports/exports', () {
      final fixture = _fixture(
        source:
            "import 'dart:io';\n"
            "import 'package:flutter/material.dart';\n"
            "export 'package:yaml/yaml.dart';\n",
      );

      final problems = checkCoreDependencies(fixture.path);
      expect(problems, hasLength(3));
      expect(problems.join('\n'), contains('dart:io'));
      expect(problems.join('\n'), contains('package:flutter/material.dart'));
      expect(problems.join('\n'), contains('package:yaml/yaml.dart'));
    });

    test('rejects missing lib directory and malformed pubspec', () {
      final root = Directory.systemTemp.createTempSync('modular_core_policy_');
      addTearDown(() => root.deleteSync(recursive: true));
      File('${root.path}/pubspec.yaml').writeAsStringSync('name: modular_core\n');
      expect(checkCoreDependencies(root.path), contains(contains('Missing lib/')));

      File('${root.path}/pubspec.yaml').writeAsStringSync('name: [unterminated\n');
      expect(checkCoreDependencies(root.path), contains(contains('not valid YAML')));
    });
  });
}
