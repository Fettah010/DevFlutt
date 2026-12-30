import 'dart:io';

import 'package:ftemplate_cli/ftemplate_cli.dart';
import 'package:test/test.dart';

void main() {
  final runner = FtemplateCommandRunner(manifestsDir: '../../manifests');
  const brickDir = '../../bricks/project';

  String pNormalize(String path) => path.replaceAll(r'\', '/');

  List<String> actualFiles(Directory dir) {
    final paths = <String>[];
    for (final entity in dir.listSync(recursive: true)) {
      if (entity is File) {
        paths.add(pNormalize(entity.path.substring(dir.path.length + 1)));
      }
    }
    return paths..sort();
  }

  group('dry-run accuracy and safe overwrite', () {
    test('dry-run lists the exact files a real generation writes', () async {
      final dryDir = Directory('${Directory.systemTemp.path}/ftemplate_dry_probe');
      final realDir = Directory('${Directory.systemTemp.path}/ftemplate_real_probe');
      for (final dir in [dryDir, realDir]) {
        if (dir.existsSync()) {
          dir.deleteSync(recursive: true);
        }
      }

      final args = [
        'create',
        '--name',
        'Dry Run',
        '--org',
        'com.example',
        '--preset',
        'blank',
        '--brick-dir',
        brickDir,
      ];
      final dryOut = StringBuffer();
      final dryCode = await runner.run([
        ...args,
        '--dry-run',
        '--output',
        dryDir.path,
      ], out: dryOut.writeln);
      expect(dryCode, 0);
      expect(dryDir.existsSync(), isFalse);

      final dryLines = dryOut.toString().split('\n');
      final start = dryLines.indexOf('Planned files:') + 1;
      final end = dryLines.indexWhere((line) => line.startsWith('Dry run'));
      final listed = dryLines.sublist(start, end).map((line) => line.trim()).toList()..sort();
      expect(listed, contains('pubspec.yaml'));
      expect(listed, contains('.devflutt.yaml'));
      expect(listed, contains('lib/main.dart'));

      final realCode = await runner.run([...args, '--output', realDir.path]);
      expect(realCode, 0);
      expect(actualFiles(realDir), listed);
      realDir.deleteSync(recursive: true);
    });

    test('dry-run reports non-empty destinations accurately', () async {
      final outDir = Directory('${Directory.systemTemp.path}/ftemplate_occupied_probe');
      if (outDir.existsSync()) {
        outDir.deleteSync(recursive: true);
      }
      outDir.createSync(recursive: true);
      File('${outDir.path}/user_file.txt').writeAsStringSync('keep me');

      final dryOut = StringBuffer();
      const occupiedArgs = [
        'create',
        '--name',
        'Occupied App',
        '--org',
        'com.example',
        '--preset',
        'blank',
        '--brick-dir',
        brickDir,
        '--dry-run',
      ];
      final refusedDry = await runner.run([
        ...occupiedArgs,
        '--output',
        outDir.path,
      ], out: dryOut.writeln);
      expect(refusedDry, 0);
      expect(dryOut.toString(), contains('Overwrite: refused (use --force)'));
      expect(File('${outDir.path}/user_file.txt').readAsStringSync(), 'keep me');

      final realRefusal = await runner.run([
        ...occupiedArgs.where((arg) => arg != '--dry-run'),
        '--output',
        outDir.path,
      ]);
      expect(realRefusal, 64);
      expect(File('${outDir.path}/user_file.txt').readAsStringSync(), 'keep me');

      final out = StringBuffer();
      const forceArgs = [
        'create',
        '--name',
        'Occupied App',
        '--org',
        'com.example',
        '--preset',
        'blank',
        '--brick-dir',
        brickDir,
      ];
      final forcedDry = await runner.run([
        ...forceArgs,
        '--dry-run',
        '--force',
        '--output',
        outDir.path,
      ], out: out.writeln);
      expect(forcedDry, 0);
      expect(out.toString(), contains('Overwrite: yes (--force)'));
      expect(File('${outDir.path}/user_file.txt').readAsStringSync(), 'keep me');

      final real = await runner.run([...forceArgs, '--force', '--output', outDir.path]);
      expect(real, 0);
      expect(File('${outDir.path}/pubspec.yaml').existsSync(), isTrue);
      expect(File('${outDir.path}/user_file.txt').existsSync(), isFalse);
      expect(outDir.listSync().where((e) => e.path.contains('ftemplate-backup')).isEmpty, isTrue);
      outDir.deleteSync(recursive: true);
    });
  });
}
