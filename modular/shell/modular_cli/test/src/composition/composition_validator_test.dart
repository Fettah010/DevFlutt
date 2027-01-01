import 'package:modular_cli/modular_cli.dart';
import 'package:modular_core/modular_core.dart';
import 'package:test/test.dart';

const _capabilitiesBlock = '''capabilities:
  - id: auth
    contract: { source: path, ref: capabilities/auth/contract, version: 1 }
    frontend: { source: git, url: https://github.com/acme/auth_frontend.git, ref: v1.2.0 }
    backend: { source: hosted, package: auth_rest, version: 1.0.0 }
  - id: catalog
    contract: { source: path, ref: capabilities/catalog/contract, version: 1 }
    frontend: { source: path, ref: capabilities/catalog/frontend }
    backend: { source: git, url: git@github.com:acme/catalog_rest.git, ref: v0.8.0, version: 2 }''';

const _validYaml =
    '''schemaVersion: 1
composition: shop
$_capabilitiesBlock
runtime: local-host
''';

const _minimalYaml = '''schemaVersion: 1
composition: shop
capabilities:
  - id: auth
    contract: { source: path, ref: capabilities/auth/contract }
runtime: local-host
''';

const _minimalEntry = '''  - id: auth
    contract: { source: path, ref: capabilities/auth/contract }''';

String _edit(String yaml, List<(String, String)> edits) {
  var result = yaml;
  for (final (oldText, newText) in edits) {
    if (!result.contains(oldText)) {
      throw StateError('Fixture edit did not match: $oldText');
    }
    result = result.replaceFirst(oldText, newText);
  }
  if (result == yaml) {
    throw StateError('Fixture edit produced no change');
  }
  return result;
}

String _minimalContract(String replacement) =>
    _edit(_minimalYaml, [(_minimalEntry, '  - id: auth\n    contract: $replacement')]);

final class _RejectCase {
  const _RejectCase(this.name, this.yaml, this.path, this.fragment);

  final String name;
  final String yaml;
  final String path;
  final String fragment;
}

final _rejectCases = <_RejectCase>[
  _RejectCase('invalid YAML syntax', 'schemaVersion: [unterminated\n', r'$', 'Invalid YAML'),
  _RejectCase('non-mapping document', '- schemaVersion: 1\n', r'$', 'Expected a YAML mapping'),
  _RejectCase(
    'duplicate YAML mapping key',
    _edit(_validYaml, [('composition: shop\n', 'composition: shop\ncomposition: shop\n')]),
    r'$',
    'Duplicate mapping key',
  ),
  _RejectCase(
    'missing schemaVersion',
    _edit(_validYaml, [('schemaVersion: 1\n', '')]),
    'schemaVersion',
    'Missing required field',
  ),
  _RejectCase(
    'unsupported schemaVersion',
    _edit(_validYaml, [('schemaVersion: 1', 'schemaVersion: 2')]),
    'schemaVersion',
    'Unsupported schemaVersion',
  ),
  _RejectCase(
    'non-integer schemaVersion',
    _edit(_validYaml, [('schemaVersion: 1', 'schemaVersion: "1"')]),
    'schemaVersion',
    'Expected integer schemaVersion',
  ),
  _RejectCase(
    'missing composition',
    _edit(_validYaml, [('composition: shop\n', '')]),
    'composition',
    'Missing required field',
  ),
  _RejectCase(
    'invalid composition id',
    _edit(_validYaml, [('composition: shop', 'composition: Shop')]),
    'composition',
    'Invalid composition id',
  ),
  _RejectCase(
    'non-string composition id',
    _edit(_validYaml, [('composition: shop', 'composition: 1')]),
    'composition',
    'Invalid composition id',
  ),
  _RejectCase(
    'missing capabilities',
    _edit(_validYaml, [('$_capabilitiesBlock\n', '')]),
    'capabilities',
    'Missing required field',
  ),
  _RejectCase(
    'capabilities not a list',
    _edit(_validYaml, [(_capabilitiesBlock, 'capabilities: auth')]),
    'capabilities',
    'Expected a non-empty list',
  ),
  _RejectCase(
    'empty capabilities list',
    _edit(_validYaml, [(_capabilitiesBlock, 'capabilities: []')]),
    'capabilities',
    'at least one capability',
  ),
  _RejectCase(
    'missing runtime',
    _edit(_validYaml, [('runtime: local-host\n', '')]),
    'runtime',
    'Missing required field',
  ),
  _RejectCase(
    'invalid runtime value',
    _edit(_validYaml, [('runtime: local-host', 'runtime: local')]),
    'runtime',
    'Invalid runtime',
  ),
  _RejectCase(
    'non-string runtime',
    _edit(_validYaml, [('runtime: local-host', 'runtime: 1')]),
    'runtime',
    'Invalid runtime',
  ),
  _RejectCase(
    'unknown top-level field',
    _edit(_validYaml, [('composition: shop\n', 'composition: shop\nowner: team\n')]),
    'owner',
    'Unknown field',
  ),
  _RejectCase(
    'capability entry not mapping',
    _edit(_minimalYaml, [(_minimalEntry, '  - auth')]),
    'capabilities[0]',
    'Expected a mapping',
  ),
  _RejectCase(
    'unknown capability field',
    _edit(_minimalYaml, [('  - id: auth\n', '  - id: auth\n    description: auth\n')]),
    'capabilities[0].description',
    'Unknown field',
  ),
  _RejectCase(
    'missing capability id',
    _edit(_minimalYaml, [
      (_minimalEntry, '  - contract: { source: path, ref: capabilities/auth/contract }'),
    ]),
    'capabilities[0].id',
    'Missing required field',
  ),
  _RejectCase(
    'invalid capability id with uppercase',
    _edit(_minimalYaml, [('  - id: auth\n', '  - id: Auth\n')]),
    'capabilities[0].id',
    'Invalid capability id',
  ),
  _RejectCase(
    'non-string capability id',
    _edit(_minimalYaml, [('  - id: auth\n', '  - id: 1\n')]),
    'capabilities[0].id',
    'Invalid capability id',
  ),
  _RejectCase(
    'duplicate capability ids',
    _edit(_validYaml, [('  - id: catalog\n', '  - id: auth\n')]),
    'capabilities[1].id',
    'Duplicate capability id',
  ),
  _RejectCase(
    'missing contract part',
    _edit(_minimalYaml, [
      (
        _minimalEntry,
        '  - id: auth\n    frontend: { source: path, ref: capabilities/auth/frontend }',
      ),
    ]),
    'capabilities[0].contract',
    'Missing required part',
  ),
  _RejectCase(
    'capability with no parts',
    _edit(_minimalYaml, [('$_minimalEntry\n', '  - id: auth\n')]),
    'capabilities[0].contract',
    'Missing required part',
  ),
  _RejectCase(
    'unknown part field',
    _edit(_minimalYaml, [
      (_minimalEntry, '$_minimalEntry\n    database: { source: path, ref: db }'),
    ]),
    'capabilities[0].database',
    'Unknown field',
  ),
  _RejectCase(
    'part source not mapping',
    _minimalContract('capabilities/auth/contract'),
    'capabilities[0].contract',
    'Expected a source mapping',
  ),
  _RejectCase(
    'missing source discriminator',
    _minimalContract('{ ref: capabilities/auth/contract }'),
    'capabilities[0].contract.source',
    'Missing required field "source"',
  ),
  _RejectCase(
    'non-string source discriminator',
    _minimalContract('{ source: 1, ref: capabilities/auth/contract }'),
    'capabilities[0].contract.source',
    'Expected source to be a string',
  ),
  _RejectCase(
    'unknown source kind',
    _minimalContract('{ source: tarball, ref: capabilities/auth/contract }'),
    'capabilities[0].contract.source',
    'Unknown source "tarball"',
  ),
  _RejectCase(
    'path missing ref',
    _minimalContract('{ source: path }'),
    'capabilities[0].contract.ref',
    'Missing required field "ref"',
  ),
  _RejectCase(
    'path ref absolute',
    _minimalContract('{ source: path, ref: /capabilities/auth/contract }'),
    'capabilities[0].contract.ref',
    'Invalid path ref',
  ),
  _RejectCase(
    'path ref with backslash',
    _minimalContract("{ source: path, ref: 'capabilities\\auth\\contract' }"),
    'capabilities[0].contract.ref',
    'Invalid path ref',
  ),
  _RejectCase(
    'path ref with drive prefix',
    _minimalContract('{ source: path, ref: C:/capabilities/auth/contract }'),
    'capabilities[0].contract.ref',
    'Invalid path ref',
  ),
  _RejectCase(
    'path ref with parent traversal',
    _minimalContract('{ source: path, ref: ../shared/contract }'),
    'capabilities[0].contract.ref',
    'Invalid path ref',
  ),
  _RejectCase(
    'path ref with trailing slash',
    _minimalContract('{ source: path, ref: capabilities/auth/contract/ }'),
    'capabilities[0].contract.ref',
    'Invalid path ref',
  ),
  _RejectCase(
    'path ref non-string',
    _minimalContract('{ source: path, ref: 1 }'),
    'capabilities[0].contract.ref',
    'Invalid path ref',
  ),
  _RejectCase(
    'path version below 1',
    _minimalContract('{ source: path, ref: capabilities/auth/contract, version: 0 }'),
    'capabilities[0].contract.version',
    'Invalid version',
  ),
  _RejectCase(
    'path version non-integer',
    _minimalContract('{ source: path, ref: capabilities/auth/contract, version: "1" }'),
    'capabilities[0].contract.version',
    'Expected an integer version',
  ),
  _RejectCase(
    'path source with hosted field',
    _minimalContract('{ source: path, ref: capabilities/auth/contract, package: auth_contract }'),
    'capabilities[0].contract.package',
    'Unknown field "package" for source "path"',
  ),
  _RejectCase(
    'git missing url',
    _minimalContract('{ source: git, ref: v1.0.0 }'),
    'capabilities[0].contract.url',
    'Missing required field "url"',
  ),
  _RejectCase(
    'git missing ref',
    _minimalContract('{ source: git, url: https://github.com/acme/auth_contract.git }'),
    'capabilities[0].contract.ref',
    'Missing required field "ref"',
  ),
  _RejectCase(
    'git url with unsupported scheme',
    _minimalContract('{ source: git, url: ftp://example.com/auth_contract.git, ref: v1.0.0 }'),
    'capabilities[0].contract.url',
    'Invalid git url',
  ),
  _RejectCase(
    'git url local path without scheme',
    _minimalContract('{ source: git, url: auth/contract, ref: v1.0.0 }'),
    'capabilities[0].contract.url',
    'Invalid git url',
  ),
  _RejectCase(
    'git url with whitespace',
    _minimalContract(
      '{ source: git, url: "https://github.com/acme/auth contract.git", ref: v1.0.0 }',
    ),
    'capabilities[0].contract.url',
    'Invalid git url',
  ),
  _RejectCase(
    'git ref with whitespace',
    _minimalContract('{ source: git, url: https://github.com/acme/auth_contract.git, ref: "v 1" }'),
    'capabilities[0].contract.ref',
    'Invalid git ref',
  ),
  _RejectCase(
    'git ref empty',
    _minimalContract('{ source: git, url: https://github.com/acme/auth_contract.git, ref: "" }'),
    'capabilities[0].contract.ref',
    'Invalid git ref',
  ),
  _RejectCase(
    'git source with hosted field',
    _minimalContract(
      '{ source: git, url: https://github.com/acme/auth_contract.git, ref: v1.0.0, '
      'package: auth_contract }',
    ),
    'capabilities[0].contract.package',
    'Unknown field "package" for source "git"',
  ),
  _RejectCase(
    'git version below 1',
    _minimalContract(
      '{ source: git, url: https://github.com/acme/auth_contract.git, ref: v1.0.0, version: 0 }',
    ),
    'capabilities[0].contract.version',
    'Invalid version',
  ),
  _RejectCase(
    'hosted missing package',
    _minimalContract('{ source: hosted, version: 1.0.0 }'),
    'capabilities[0].contract.package',
    'Missing required field "package"',
  ),
  _RejectCase(
    'hosted missing version',
    _minimalContract('{ source: hosted, package: auth_contract }'),
    'capabilities[0].contract.version',
    'Missing required field "version"',
  ),
  _RejectCase(
    'hosted package with uppercase',
    _minimalContract('{ source: hosted, package: AuthContract, version: 1.0.0 }'),
    'capabilities[0].contract.package',
    'Invalid hosted package name',
  ),
  _RejectCase(
    'hosted package with hyphen',
    _minimalContract('{ source: hosted, package: auth-contract, version: 1.0.0 }'),
    'capabilities[0].contract.package',
    'Invalid hosted package name',
  ),
  _RejectCase(
    'hosted version with caret range',
    _minimalContract('{ source: hosted, package: auth_contract, version: ^1.0.0 }'),
    'capabilities[0].contract.version',
    'Invalid hosted version',
  ),
  _RejectCase(
    'hosted version not semver',
    _minimalContract('{ source: hosted, package: auth_contract, version: latest }'),
    'capabilities[0].contract.version',
    'Invalid hosted version',
  ),
  _RejectCase(
    'hosted version integer',
    _minimalContract('{ source: hosted, package: auth_contract, version: 1 }'),
    'capabilities[0].contract.version',
    'Invalid hosted version',
  ),
  _RejectCase(
    'hosted source with path field',
    _minimalContract('{ source: hosted, package: auth_contract, version: 1.0.0, ref: main }'),
    'capabilities[0].contract.ref',
    'Unknown field "ref" for source "hosted"',
  ),
  _RejectCase(
    'invalid backend source version',
    _edit(_validYaml, [
      (
        'backend: { source: hosted, package: auth_rest, version: 1.0.0 }',
        'backend: { source: hosted, package: auth_rest, version: latest }',
      ),
    ]),
    'capabilities[0].backend.version',
    'Invalid hosted version',
  ),
];

void main() {
  const validator = CompositionValidator();

  final acceptCases = <(String, String)>[
    ('full composition sketch', _validYaml),
    ('CRLF line endings', _validYaml.replaceAll('\n', '\r\n')),
    (
      'in-process hosted contract with prerelease version',
      'schemaVersion: 1\n'
          'composition: shop\n'
          'capabilities:\n'
          '  - id: auth\n'
          '    contract: { source: hosted, package: auth_contract, version: 1.0.0-beta.1 }\n'
          'runtime: in-process\n',
    ),
    (
      'remote runtime with git file url',
      'schemaVersion: 1\n'
          'composition: shop\n'
          'capabilities:\n'
          '  - id: auth\n'
          '    contract: { source: git, url: file:///C:/repos/auth_contract, ref: main }\n'
          'runtime: remote\n',
    ),
    (
      'ssh git url with port',
      'schemaVersion: 1\n'
          'composition: shop\n'
          'capabilities:\n'
          '  - id: catalog\n'
          '    contract: { source: git, url: ssh://git@example.com:2222/acme/catalog.git, '
          'ref: 9fceb02 }\n'
          'runtime: local-host\n',
    ),
    (
      'contract and backend without frontend',
      'schemaVersion: 1\n'
          'composition: shop\n'
          'capabilities:\n'
          '  - id: auth\n'
          '    contract: { source: path, ref: capabilities/auth/contract }\n'
          '    backend: { source: path, ref: capabilities/auth/backend }\n'
          'runtime: in-process\n',
    ),
  ];

  final executed = <String>[];

  tearDownAll(() {
    final expected = acceptCases.length + _rejectCases.length;
    expect(executed, hasLength(expected), reason: 'every enumerated matrix case must run');
  });

  group('composition descriptor matrix', () {
    test('enumerates unique named cases', () {
      final names = [...acceptCases.map((c) => c.$1), ..._rejectCases.map((c) => c.name)];
      expect(names.toSet(), hasLength(names.length));
      expect(names, hasLength(63));
    });

    for (final (name, yaml) in acceptCases) {
      test('accepts: $name', () {
        executed.add('accepts: $name');
        final result = validator.parseYaml(yaml);

        expect(result, isA<Ok<ModularComposition>>());
      });
    }

    for (final rejectCase in _rejectCases) {
      test('rejects: ${rejectCase.name}', () {
        executed.add('rejects: ${rejectCase.name}');
        final result = validator.parseYaml(rejectCase.yaml);

        expect(result, isA<Err<ModularComposition>>());
        final error = (result as Err<ModularComposition>).error;
        expect(error, isA<SchemaError>());
        final schemaError = error as SchemaError;
        expect(schemaError.code, 'schema_invalid');
        expect(
          schemaError.issues,
          contains(
            predicate<ValidationIssue>(
              (issue) =>
                  issue.path == rejectCase.path && issue.message.contains(rejectCase.fragment),
            ),
          ),
          reason: 'issues were: ${schemaError.issues.join(' | ')}',
        );
      });
    }
  });

  group('composition model', () {
    test('parses the full sketch into typed fields', () {
      final result = validator.parseYaml(_validYaml);
      final composition = (result as Ok<ModularComposition>).value;

      expect(composition.schemaVersion, 1);
      expect(composition.composition, 'shop');
      expect(composition.runtime, CompositionRuntime.localHost);
      expect(composition.capabilities, hasLength(2));

      final auth = composition.capabilities[0];
      expect(auth.id, 'auth');
      expect(auth.parts, hasLength(3));
      expect(
        auth.sourceFor(CapabilityPart.contract),
        equals(const PathPartSource(ref: 'capabilities/auth/contract', version: 1)),
      );
      expect(
        auth.sourceFor(CapabilityPart.frontend),
        equals(
          const GitPartSource(url: 'https://github.com/acme/auth_frontend.git', ref: 'v1.2.0'),
        ),
      );
      expect(
        auth.sourceFor(CapabilityPart.backend),
        equals(const HostedPartSource(package: 'auth_rest', version: '1.0.0')),
      );

      final catalog = composition.capabilities[1];
      expect(catalog.id, 'catalog');
      expect(catalog.sourceFor(CapabilityPart.contract), isA<PathPartSource>());
      expect(catalog.sourceFor(CapabilityPart.frontend), isA<PathPartSource>());
      expect(catalog.sourceFor(CapabilityPart.backend), isA<GitPartSource>());
      final catalogBackend = catalog.sourceFor(CapabilityPart.backend) as GitPartSource;
      expect(catalogBackend.url, 'git@github.com:acme/catalog_rest.git');
      expect(catalogBackend.version, 2);
    });

    test('returns an immutable parsed model', () {
      final result = validator.parseYaml(_validYaml);
      final composition = (result as Ok<ModularComposition>).value;

      expect(
        () => composition.capabilities.add(
          CapabilityComposition(id: 'extra', parts: <CapabilityPart, PartSource>{}),
        ),
        throwsUnsupportedError,
      );
      expect(
        () => composition.capabilities.first.parts[CapabilityPart.frontend] = const PathPartSource(
          ref: 'x',
        ),
        throwsUnsupportedError,
      );
    });

    test('aggregates multiple issues into one actionable error', () {
      final yaml = _edit(_validYaml, [
        ('composition: shop', 'composition: Shop'),
        ('runtime: local-host', 'runtime: local'),
      ]);
      final result = validator.parseYaml(yaml, sourceName: 'custom-modular.yaml');

      expect(result, isA<Err<ModularComposition>>());
      final error = (result as Err<ModularComposition>).error;
      expect(error, isA<SchemaError>());
      final schemaError = error as SchemaError;
      expect(schemaError.source, 'custom-modular.yaml');
      expect(
        schemaError.issues.map((issue) => issue.path),
        containsAll(['composition', 'runtime']),
      );
      expect(schemaError.issues, hasLength(2));
      expect(
        schemaError.message,
        startsWith('custom-modular.yaml: composition: Invalid composition'),
      );
      expect(schemaError.message, endsWith('(+1 more)'));
    });

    test('validate accepts an already-decoded plain map', () {
      final result = validator.validate(<String, Object?>{
        'schemaVersion': 1,
        'composition': 'shop',
        'capabilities': <Object?>[
          <String, Object?>{
            'id': 'auth',
            'contract': <String, Object?>{'source': 'path', 'ref': 'capabilities/auth/contract'},
          },
        ],
        'runtime': 'local-host',
      });

      expect(result, isA<Ok<ModularComposition>>());
    });
  });
}
