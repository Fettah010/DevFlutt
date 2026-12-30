import 'dart:io';

import 'package:ftemplate_cli/ftemplate_cli.dart';
import 'package:test/test.dart';

void main() {
  final repository = ManifestRepository(manifestsDir: '../../manifests');
  final runner = FtemplateCommandRunner(manifestsDir: '../../manifests');

  group('manifest-to-generated-output parity', () {
    test('nativeChanges and outputs match generated files and native edits', () async {
      final modules = repository.loadModules();
      final firestore = repository.moduleById('backend-firestore', modules)!;
      final background = repository.moduleById('background-work', modules)!;
      final authCore = repository.moduleById('auth-core', modules)!;

      expect(firestore.nativeChanges.android.join(' '), contains('cloud_firestore namespace'));
      expect(background.nativeChanges.android.join(' '), contains('plugin\'s merged manifest'));
      expect(authCore.outputs, isNot(contains('lib/core/auth/auth_controller.dart')));
      expect(authCore.outputs, contains('lib/core/auth/fake_auth_adapter.dart'));

      final outDir = Directory('${Directory.systemTemp.path}/ftemplate_manifest_parity_probe');
      if (outDir.existsSync()) {
        outDir.deleteSync(recursive: true);
      }
      final code = await runner.run([
        'create',
        '--name',
        'Parity App',
        '--org',
        'com.example',
        '--preset',
        'core',
        '--auth',
        'rest',
        '--brick-dir',
        '../../bricks/project',
        '--output',
        outDir.path,
      ]);
      expect(code, 0);

      for (final output in authCore.outputs) {
        expect(File('${outDir.path}/$output').existsSync(), isTrue, reason: output);
      }
      outDir.deleteSync(recursive: true);
    });

    test('Firestore native change appears in the dry-run summary', () async {
      final out = StringBuffer();
      final code = await runner.run([
        'create',
        '--name',
        'Firestore App',
        '--org',
        'com.example',
        '--preset',
        'blank',
        '--backend',
        'firebase',
        '--brick-dir',
        '../../bricks/project',
        '--dry-run',
        '--output',
        '${Directory.systemTemp.path}/ftemplate_firestore_dry_probe',
      ], out: out.writeln);
      expect(code, 0);
      expect(out.toString(), contains('cloud_firestore namespace'));
    });
  });
}
