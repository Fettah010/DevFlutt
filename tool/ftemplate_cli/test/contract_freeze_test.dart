import 'dart:convert';
import 'dart:io';

import 'package:ftemplate_cli/ftemplate_cli.dart';
import 'package:test/test.dart';

void main() {
  final repository = ManifestRepository(manifestsDir: '../../manifests');

  group('v0.11.0 public contract freeze', () {
    test('module IDs and manifest schema version are unchanged', () {
      const expected = <String>[
        'app-updates',
        'architecture-core',
        'auth-core',
        'auth-firebase',
        'auth-rest',
        'auth-supabase',
        'backend-firestore',
        'backend-supabase',
        'background-work',
        'commerce',
        'commerce-persistence',
        'design-system',
        'diagnostics',
        'feature-example',
        'firebase-core',
        'local-database',
        'local-notifications',
        'localization',
        'logging',
        'navigation',
        'networking',
        'offline-data',
        'preferences',
        'secure-storage',
        'showcase',
        'state-riverpod',
        'supabase-core',
      ];
      final modules = repository.loadModules();
      final ids = modules.map((module) => module.id).toList()..sort();

      expect(ids, expected);
      expect(modules.every((module) => module.version >= 1), isTrue);

      final schema = jsonDecode(
        File('../../manifests/schema/module.schema.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final properties = schema['properties'] as Map<String, dynamic>;
      final version = properties['version'] as Map<String, dynamic>;
      expect(version['type'], 'integer');
      expect(version['minimum'], 1);
    });

    test('preset IDs and CLI command surface are unchanged', () async {
      const expectedPresets = <String>['blank', 'commerce', 'core', 'demo', 'full', 'recommended'];
      final presets = repository.loadPresets().map((preset) => preset.id).toList()..sort();
      expect(presets, expectedPresets);

      final out = StringBuffer();
      final code = await FtemplateCommandRunner(manifestsDir: '../../manifests')
          .run([], out: out.writeln);
      expect(code, 64);
      for (final command in ['create', 'list-modules', 'explain-module', 'validate', 'version']) {
        expect(out.toString(), contains(command));
      }
    });
  });
}
