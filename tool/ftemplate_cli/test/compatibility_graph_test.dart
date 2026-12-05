import 'package:ftemplate_cli/src/graph/compatibility_exception.dart';
import 'package:ftemplate_cli/src/graph/compatibility_graph.dart';
import 'package:ftemplate_cli/src/manifest/manifest_repository.dart';
import 'package:ftemplate_cli/src/manifest/module_manifest.dart';
import 'package:test/test.dart';

void main() {
  ModuleManifest manifest({
    required String id,
    List<String> requires = const [],
    List<String> conflictsWith = const [],
  }) => ModuleManifest(
    id: id,
    version: 1,
    category: 'test',
    summary: 'Test module.',
    requires: requires,
    conflictsWith: conflictsWith,
    platforms: const ['android', 'ios'],
    pubDependencies: const [],
    nativeChanges: const NativeChanges(android: [], ios: []),
    permissions: const [],
    configKeys: const [],
    privacy: const ManifestPrivacy(network: false, telemetry: false),
    outputs: ['lib/$id.dart'],
    requiredSetup: const [],
    tests: const ManifestTests(unit: true, widget: false, integration: 'none'),
  );

  final graph = CompatibilityGraph([
    manifest(id: 'architecture-core'),
    manifest(id: 'state-riverpod', requires: ['architecture-core']),
    manifest(id: 'navigation', requires: ['architecture-core', 'state-riverpod']),
    manifest(id: 'conflicting-a', conflictsWith: ['conflicting-b']),
    manifest(id: 'conflicting-b', conflictsWith: ['conflicting-a']),
  ]);

  group('CompatibilityGraph', () {
    test('resolves a valid selection with transitive requirements', () {
      final resolved = graph.resolve(['navigation']);

      expect(resolved.map((module) => module.id), [
        'architecture-core',
        'state-riverpod',
        'navigation',
      ]);
    });

    test('resolves an empty selection', () {
      expect(graph.resolve([]), isEmpty);
    });

    test('rejects an unknown module', () {
      expect(
        () => graph.resolve(['does-not-exist']),
        throwsA(
          isA<CompatibilityException>().having(
            (error) => error.message,
            'message',
            contains('Unknown module "does-not-exist"'),
          ),
        ),
      );
    });

    test('rejects a missing requirement', () {
      final incomplete = CompatibilityGraph([
        manifest(id: 'navigation', requires: ['architecture-core']),
      ]);

      expect(
        () => incomplete.resolve(['navigation']),
        throwsA(
          isA<CompatibilityException>().having(
            (error) => error.message,
            'message',
            contains('Unknown module'),
          ),
        ),
      );
    });

    test('rejects conflicting modules', () {
      expect(
        () => graph.resolve(['conflicting-a', 'conflicting-b']),
        throwsA(
          isA<CompatibilityException>().having(
            (error) => error.message,
            'message',
            contains('conflict'),
          ),
        ),
      );
    });

    test('rejects a circular dependency', () {
      final cyclic = CompatibilityGraph([
        manifest(id: 'a', requires: ['b']),
        manifest(id: 'b', requires: ['a']),
      ]);

      expect(
        () => cyclic.resolve(['a']),
        throwsA(
          isA<CompatibilityException>().having(
            (error) => error.message,
            'message',
            contains('Circular dependency'),
          ),
        ),
      );
    });

    test('exposes known module ids', () {
      expect(graph.moduleIds, containsAll(['architecture-core', 'navigation']));
    });

    test('classifies every pair in the shipped module manifests', () {
      final manifests = ManifestRepository(manifestsDir: '../../manifests').loadModules();
      final byId = {for (final manifest in manifests) manifest.id: manifest};
      final shippedGraph = CompatibilityGraph(manifests);
      final ids = byId.keys.toList()..sort();
      var compatiblePairs = 0;
      var conflictingPairs = 0;
      var platformDisjointPairs = 0;
      var iosRestrictedPairs = 0;

      expect(byId.length, manifests.length, reason: 'module IDs must be unique');
      for (final manifest in manifests) {
        for (final dependency in manifest.requires) {
          expect(byId, contains(dependency), reason: '${manifest.id} requires $dependency');
        }
        for (final conflict in manifest.conflictsWith) {
          expect(byId, contains(conflict), reason: '${manifest.id} conflicts with $conflict');
        }
      }

      for (var left = 0; left < ids.length; left++) {
        for (var right = left + 1; right < ids.length; right++) {
          final firstId = ids[left];
          final secondId = ids[right];
          final first = byId[firstId]!;
          final second = byId[secondId]!;
          final sharedPlatforms = first.platforms.toSet().intersection(second.platforms.toSet());
          if (sharedPlatforms.isEmpty) platformDisjointPairs++;
          if (!first.platforms.contains('ios') || !second.platforms.contains('ios')) {
            iosRestrictedPairs++;
          }

          try {
            final resolved = shippedGraph.resolve([firstId, secondId]);
            final resolvedIds = resolved.map((module) => module.id).toSet();
            expect(resolvedIds, containsAll([firstId, secondId]), reason: '$firstId + $secondId');

            for (final module in resolved) {
              for (final dependency in module.requires) {
                expect(resolvedIds, contains(dependency), reason: '$firstId + $secondId');
                expect(
                  resolved.indexWhere((candidate) => candidate.id == dependency),
                  lessThan(resolved.indexOf(module)),
                  reason: '$dependency must be ordered before ${module.id}',
                );
              }
            }
            compatiblePairs++;
          } on CompatibilityException catch (error) {
            expect(error.message, contains('conflict'), reason: '$firstId + $secondId');
            conflictingPairs++;
          }
        }
      }

      final expectedPairs = ids.length * (ids.length - 1) ~/ 2;
      expect(expectedPairs, 351);
      expect(compatiblePairs, greaterThan(0));
      expect(conflictingPairs, greaterThan(0));
      expect(platformDisjointPairs, 0);
      expect(iosRestrictedPairs, greaterThan(0));
      // These totals are repeated in the v0.10.0 plan/report as the coverage ledger.
      print(
        'Manifest pair coverage: $expectedPairs pairs; '
        '$compatiblePairs graph-compatible; $conflictingPairs conflict-rejected; '
        '$iosRestrictedPairs include an Android-only module; '
        '$platformDisjointPairs have no shared platform.',
      );
    });
  });
}
