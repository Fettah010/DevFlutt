import 'dart:io';

import 'package:ftemplate_cli/ftemplate_cli.dart';
import 'package:test/test.dart';

void main() {
  group('version', () {
    test('release identifier is consistent across pubspec, changelog, CLI and metadata', () {
      const expected = '0.11.0-rc.1';
      final pubspec = File('../../pubspec.yaml').readAsStringSync();
      final changelog = File('../../CHANGELOG.md').readAsStringSync();

      expect(packageVersion, expected);
      expect(pubspec, contains('version: $expected'));
      expect(changelog, contains('## [$expected]'));
      final planner = ProjectPlanner(ManifestRepository(manifestsDir: '../../manifests'));
      final plan = planner.plan(
        ProjectSpec(
          name: 'Version Probe',
          org: 'com.example',
          preset: 'blank',
          output: Directory.systemTemp.path,
          platforms: const ['android'],
          modules: const [],
        ),
      );
      expect(TemplateMetadata().build(plan), contains('template_version: $expected'));
    });

    test('prints the package version', () async {
      final out = StringBuffer();
      final code = await FtemplateCommandRunner().run(['version'], out: out.writeln);

      expect(code, 0);
      expect(out.toString(), contains(packageVersion));
    });

    test('usage is printed when no command is given', () async {
      final out = StringBuffer();
      final code = await FtemplateCommandRunner().run([], out: out.writeln);

      expect(code, 64);
      expect(out.toString(), contains('Usage:'));
    });

    test('an unknown command returns a usage error', () async {
      final out = StringBuffer();
      final code = await FtemplateCommandRunner().run(['nope'], out: out.writeln);

      expect(code, 64);
    });
  });
}
