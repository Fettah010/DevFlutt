// Checks that `modular_core` stays pure Dart: zero runtime dependencies and no
// `dart:` or `package:` imports/exports under `lib/`.
//
// Usage (from modular/shell/modular_cli):
//
//   dart tool/check_core_dependencies.dart
//   dart tool/check_core_dependencies.dart <modular_core_dir>

import 'dart:io';

import 'package:yaml/yaml.dart';

const String _defaultCoreDirectory = '../../core/modular_core';

/// Returns every policy violation found in [coreDirectory].
List<String> checkCoreDependencies(String coreDirectory) {
  final problems = <String>[];
  final pubspecFile = File('$coreDirectory/pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    return <String>['Missing pubspec.yaml in $coreDirectory.'];
  }
  final Object? decoded;
  try {
    decoded = loadYaml(pubspecFile.readAsStringSync());
  } on YamlException catch (error) {
    return <String>['$coreDirectory/pubspec.yaml is not valid YAML: ${error.message}.'];
  }
  if (decoded is! YamlMap) {
    return <String>['$coreDirectory/pubspec.yaml is not a YAML mapping.'];
  }

  final dependencies = decoded['dependencies'];
  if (dependencies is YamlMap && dependencies.isNotEmpty) {
    for (final entry in dependencies.entries) {
      problems.add(
        'modular_core must have no runtime dependencies, found "${entry.key}" in dependencies.',
      );
    }
  } else if (dependencies != null && dependencies is! YamlMap) {
    problems.add('modular_core dependencies must be a mapping when present.');
  }

  final devDependencies = decoded['dev_dependencies'];
  if (devDependencies is YamlMap && devDependencies.containsKey('flutter')) {
    problems.add('modular_core must not depend on Flutter, found "flutter" in dev_dependencies.');
  }

  final lib = Directory('$coreDirectory/lib');
  if (!lib.existsSync()) {
    problems.add('Missing lib/ directory in $coreDirectory.');
  } else {
    final dartFiles =
        lib
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    if (dartFiles.isEmpty) {
      problems.add('No Dart source files found under ${lib.path}.');
    }
    final directive = RegExp('''^\\s*(?:import|export)\\s+['"]([^'"]+)['"]''', multiLine: true);
    for (final file in dartFiles) {
      final source = file.readAsStringSync();
      for (final match in directive.allMatches(source)) {
        final uri = match.group(1)!;
        if (uri.startsWith('dart:') || uri.startsWith('package:')) {
          problems.add(
            '${file.path}: forbidden import "$uri"; modular_core must stay pure Dart with no '
            'dart: or package: imports/exports in lib/.',
          );
        }
      }
    }
  }
  return problems;
}

void main(List<String> arguments) {
  if (arguments.length > 1) {
    stderr.writeln('Usage: dart tool/check_core_dependencies.dart [<modular_core_dir>]');
    exitCode = 64;
    return;
  }
  final coreDirectory = arguments.isEmpty ? _defaultCoreDirectory : arguments.single;
  final problems = checkCoreDependencies(coreDirectory);
  if (problems.isNotEmpty) {
    for (final problem in problems) {
      stderr.writeln('modular_core policy failed: $problem');
    }
    exitCode = 1;
    return;
  }
  stdout.writeln(
    'modular_core dependency policy passed: zero runtime dependencies and no '
    'dart:/package: imports in lib/.',
  );
}
