import 'package:modular_cli/modular_cli.dart';
import 'package:modular_core/modular_core.dart';
import 'package:test/test.dart';

const _validYaml = '''
schemaVersion: 1
id: auth
version: 1
parts: [contract, frontend, backend]
provides:
  ports: [AuthPort@1]
  events: [session.signed_in@1, session.signed_out@1]
consumes:
  ports: [HttpClientPort@1, SecureStorePort@1]
  events: []
configKeys: [AUTH_BASE_URL]
permissions: []
tests:
  contract: dart test capabilities/auth/contract
  frontend: flutter test capabilities/auth/frontend
  backend: dart test capabilities/auth/backend
agent:
  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]
  budgetLines: 1800
''';

const _frontendOnlyYaml = '''
schemaVersion: 1
id: cart
version: 2
parts: [contract, frontend]
provides:
  ports: [CartPort@1]
  events: []
consumes:
  ports: [CatalogPort@1]
  events: [catalog.item_added@1]
configKeys: []
permissions: []
tests:
  contract: dart test capabilities/cart/contract
  frontend: flutter test capabilities/cart/frontend
agent:
  entryFiles: [capability.yaml, AGENT.md, contract/lib]
  budgetLines: 600
''';

const _backendOnlyYaml = '''
schemaVersion: 1
id: sync
version: 1
parts: [backend]
provides:
  ports: []
  events: [sync.completed@1]
consumes:
  ports: []
  events: []
configKeys: [SYNC_ENDPOINT]
permissions: [android.permission.INTERNET]
tests:
  backend: dart test capabilities/sync/backend
agent:
  entryFiles: [capability.yaml, backend/lib]
  budgetLines: 400
''';

const _agentBlock = '''
agent:
  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]
  budgetLines: 1800
''';

const _testsBlock = '''
tests:
  contract: dart test capabilities/auth/contract
  frontend: flutter test capabilities/auth/frontend
  backend: dart test capabilities/auth/backend
''';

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

final _rejectCases = <_RejectCase>[
  _RejectCase(
    'missing id',
    _edit(_validYaml, [('id: auth\n', '')]),
    'id',
    'Missing required field',
  ),
  _RejectCase(
    'missing agent block',
    _edit(_validYaml, [(_agentBlock, '')]),
    'agent',
    'Missing required field',
  ),
  _RejectCase(
    'unknown top-level field',
    _edit(_validYaml, [('schemaVersion: 1\n', 'schemaVersion: 1\nowner: team\n')]),
    'owner',
    'Unknown field',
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
    'invalid id with uppercase letter',
    _edit(_validYaml, [('id: auth', 'id: Auth')]),
    'id',
    'Invalid capability id',
  ),
  _RejectCase(
    'version below 1',
    _edit(_validYaml, [('version: 1', 'version: 0')]),
    'version',
    'Invalid version',
  ),
  _RejectCase(
    'non-integer version',
    _edit(_validYaml, [('version: 1', 'version: "1"')]),
    'version',
    'Expected an integer version',
  ),
  _RejectCase(
    'empty parts list',
    _edit(_validYaml, [('parts: [contract, frontend, backend]', 'parts: []')]),
    'parts',
    'at least one',
  ),
  _RejectCase(
    'unknown part',
    _edit(_validYaml, [('parts: [contract, frontend, backend]', 'parts: [contract, ui]')]),
    'parts[1]',
    'Invalid part',
  ),
  _RejectCase(
    'duplicate part',
    _edit(_validYaml, [
      ('parts: [contract, frontend, backend]', 'parts: [contract, frontend, frontend]'),
    ]),
    'parts[2]',
    'Duplicate part',
  ),
  _RejectCase(
    'parts is not a list',
    _edit(_validYaml, [('parts: [contract, frontend, backend]', 'parts: contract')]),
    'parts',
    'Expected a non-empty list',
  ),
  _RejectCase(
    'provides missing events',
    _edit(_validYaml, [('  events: [session.signed_in@1, session.signed_out@1]\n', '')]),
    'provides.events',
    'Missing required field',
  ),
  _RejectCase(
    'provides unknown key',
    _edit(_validYaml, [
      ('provides:\n  ports: [AuthPort@1]\n', 'provides:\n  streams: []\n  ports: [AuthPort@1]\n'),
    ]),
    'provides.streams',
    'Unknown field',
  ),
  _RejectCase(
    'port reference without version',
    _edit(_validYaml, [('ports: [AuthPort@1]', 'ports: [AuthPort]')]),
    'provides.ports[0]',
    'Expected Name@version',
  ),
  _RejectCase(
    'port name not PascalCase',
    _edit(_validYaml, [
      (
        '  ports: [HttpClientPort@1, SecureStorePort@1]\n',
        '  ports: [httpClientPort@1, SecureStorePort@1]\n',
      ),
    ]),
    'consumes.ports[0]',
    'Invalid port name',
  ),
  _RejectCase(
    'port version with leading zero',
    _edit(_validYaml, [('ports: [AuthPort@1]', 'ports: [AuthPort@01]')]),
    'provides.ports[0]',
    'Invalid port version',
  ),
  _RejectCase(
    'duplicate port reference',
    _edit(_validYaml, [
      (
        '  ports: [HttpClientPort@1, SecureStorePort@1]\n',
        '  ports: [HttpClientPort@1, HttpClientPort@1]\n',
      ),
    ]),
    'consumes.ports[1]',
    'Duplicate port reference',
  ),
  _RejectCase(
    'invalid event topic',
    _edit(_validYaml, [
      (
        '  events: [session.signed_in@1, session.signed_out@1]\n',
        '  events: [session-signed-in@1]\n',
      ),
    ]),
    'provides.events[0]',
    'Invalid event topic',
  ),
  _RejectCase(
    'invalid config key',
    _edit(_validYaml, [('configKeys: [AUTH_BASE_URL]', 'configKeys: [auth_url]')]),
    'configKeys[0]',
    'Invalid config key',
  ),
  _RejectCase(
    'duplicate config key',
    _edit(_validYaml, [
      ('configKeys: [AUTH_BASE_URL]', 'configKeys: [AUTH_BASE_URL, AUTH_BASE_URL]'),
    ]),
    'configKeys[1]',
    'Duplicate config key',
  ),
  _RejectCase(
    'permission with whitespace',
    _edit(_validYaml, [
      ('permissions: []', 'permissions: ["android.permission.POST NOTIFICATIONS"]'),
    ]),
    'permissions[0]',
    'Invalid permission',
  ),
  _RejectCase(
    'empty permission',
    _edit(_validYaml, [('permissions: []', 'permissions: [""]')]),
    'permissions[0]',
    'Invalid permission',
  ),
  _RejectCase(
    'duplicate permission',
    _edit(_validYaml, [
      (
        'permissions: []',
        'permissions: [android.permission.INTERNET, android.permission.INTERNET]',
      ),
    ]),
    'permissions[1]',
    'Duplicate permission',
  ),
  _RejectCase(
    'missing test command for declared part',
    _edit(_validYaml, [('  backend: dart test capabilities/auth/backend\n', '')]),
    'tests.backend',
    'Missing test command for declared part',
  ),
  _RejectCase(
    'test command for undeclared part',
    _edit(_validYaml, [('parts: [contract, frontend, backend]', 'parts: [contract, frontend]')]),
    'tests.backend',
    'not in parts',
  ),
  _RejectCase(
    'empty test command',
    _edit(_validYaml, [
      ('  contract: dart test capabilities/auth/contract\n', '  contract: "  "\n'),
    ]),
    'tests.contract',
    'must be a non-empty string',
  ),
  _RejectCase(
    'unknown tests key',
    _edit(_validYaml, [
      (
        '  backend: dart test capabilities/auth/backend\n',
        '  backend: dart test capabilities/auth/backend\n  ui: flutter test capabilities/auth/ui\n',
      ),
    ]),
    'tests.ui',
    'Unknown field',
  ),
  _RejectCase(
    'tests is not a mapping',
    _edit(_validYaml, [(_testsBlock, 'tests: []\n')]),
    'tests',
    'Expected a mapping',
  ),
  _RejectCase(
    'agent missing budgetLines',
    _edit(_validYaml, [('  budgetLines: 1800\n', '')]),
    'agent.budgetLines',
    'Missing required field',
  ),
  _RejectCase(
    'budgetLines below 1',
    _edit(_validYaml, [('budgetLines: 1800', 'budgetLines: 0')]),
    'agent.budgetLines',
    'Invalid budgetLines',
  ),
  _RejectCase(
    'empty entryFiles',
    _edit(_validYaml, [
      (
        '  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]\n',
        '  entryFiles: []\n',
      ),
    ]),
    'agent.entryFiles',
    'at least one path',
  ),
  _RejectCase(
    'absolute entry file path',
    _edit(_validYaml, [
      (
        '  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]\n',
        '  entryFiles: [/etc/passwd]\n',
      ),
    ]),
    'agent.entryFiles[0]',
    'Invalid entry file',
  ),
  _RejectCase(
    'entry file with backslash',
    _edit(_validYaml, [
      (
        '  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]\n',
        "  entryFiles: ['contract\\lib']\n",
      ),
    ]),
    'agent.entryFiles[0]',
    'Invalid entry file',
  ),
  _RejectCase(
    'entry file with parent traversal',
    _edit(_validYaml, [
      (
        '  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]\n',
        '  entryFiles: [../shared/lib]\n',
      ),
    ]),
    'agent.entryFiles[0]',
    'Invalid entry file',
  ),
  _RejectCase(
    'duplicate entry file',
    _edit(_validYaml, [
      (
        '  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]\n',
        '  entryFiles: [AGENT.md, AGENT.md]\n',
      ),
    ]),
    'agent.entryFiles[1]',
    'Duplicate entry file',
  ),
  _RejectCase(
    'entry file with drive prefix',
    _edit(_validYaml, [
      (
        '  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]\n',
        "  entryFiles: ['C:foo']\n",
      ),
    ]),
    'agent.entryFiles[0]',
    'Invalid entry file',
  ),
  _RejectCase('invalid YAML syntax', 'id: [unterminated\n', r'$', 'Invalid YAML'),
  _RejectCase('non-mapping document', '- id: auth\n', r'$', 'Expected a YAML mapping'),
  _RejectCase(
    'duplicate YAML mapping key',
    _edit(_validYaml, [('id: auth\n', 'id: auth\nid: auth\n')]),
    r'$',
    'Duplicate mapping key',
  ),
];

final class _RejectCase {
  const _RejectCase(this.name, this.yaml, this.path, this.fragment);

  final String name;
  final String yaml;
  final String path;
  final String fragment;
}

void main() {
  const validator = CapabilityDescriptorValidator();

  final acceptCases = <(String, String)>[
    ('full proposal sketch', _validYaml),
    ('CRLF line endings', _validYaml.replaceAll('\n', '\r\n')),
    ('contract and frontend only', _frontendOnlyYaml),
    ('backend only', _backendOnlyYaml),
  ];

  final executed = <String>[];

  tearDownAll(() {
    final expected = acceptCases.length + _rejectCases.length;
    expect(executed, hasLength(expected), reason: 'every enumerated matrix case must run');
  });

  group('capability descriptor matrix', () {
    test('enumerates unique named cases', () {
      final names = [...acceptCases.map((c) => c.$1), ..._rejectCases.map((c) => c.name)];
      expect(names.toSet(), hasLength(names.length));
      expect(names, hasLength(44));
    });

    for (final (name, yaml) in acceptCases) {
      test('accepts: $name', () {
        executed.add('accepts: $name');
        final result = validator.parseYaml(yaml);

        expect(result, isA<Ok<CapabilityDescriptor>>());
      });
    }

    for (final rejectCase in _rejectCases) {
      test('rejects: ${rejectCase.name}', () {
        executed.add('rejects: ${rejectCase.name}');
        final result = validator.parseYaml(rejectCase.yaml);

        expect(result, isA<Err<CapabilityDescriptor>>());
        final error = (result as Err<CapabilityDescriptor>).error;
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

  group('capability descriptor model', () {
    test('parses the full sketch into typed fields', () {
      final result = validator.parseYaml(_validYaml);
      final descriptor = (result as Ok<CapabilityDescriptor>).value;

      expect(descriptor.schemaVersion, 1);
      expect(descriptor.id, 'auth');
      expect(descriptor.version, 1);
      expect(descriptor.capability, equals(Capability(id: 'auth', version: 1)));
      expect(descriptor.parts, equals(CapabilityPart.values.toSet()));
      expect(descriptor.provides.ports, equals([Port.parse('AuthPort@1')]));
      expect(descriptor.provides.events, equals(['session.signed_in@1', 'session.signed_out@1']));
      expect(
        descriptor.consumes.ports,
        equals([Port.parse('HttpClientPort@1'), Port.parse('SecureStorePort@1')]),
      );
      expect(descriptor.consumes.events, isEmpty);
      expect(descriptor.configKeys, equals(['AUTH_BASE_URL']));
      expect(descriptor.permissions, isEmpty);
      expect(
        descriptor.tests,
        equals({
          CapabilityPart.contract: 'dart test capabilities/auth/contract',
          CapabilityPart.frontend: 'flutter test capabilities/auth/frontend',
          CapabilityPart.backend: 'dart test capabilities/auth/backend',
        }),
      );
      expect(descriptor.agent.entryFiles, hasLength(5));
      expect(descriptor.agent.entryFiles.first, 'capability.yaml');
      expect(descriptor.agent.budgetLines, 1800);
    });

    test('returns an immutable parsed model', () {
      final result = validator.parseYaml(_validYaml);
      final descriptor = (result as Ok<CapabilityDescriptor>).value;

      expect(() => descriptor.provides.ports.add(Port.parse('CartPort@1')), throwsUnsupportedError);
      expect(() => descriptor.parts.add(CapabilityPart.values.first), throwsUnsupportedError);
      expect(() => descriptor.agent.entryFiles.add('extra.md'), throwsUnsupportedError);
    });

    test('aggregates multiple issues into one actionable error', () {
      final yaml = _edit(_validYaml, [('id: auth', 'id: Auth'), ('version: 1', 'version: 0')]);
      final result = validator.parseYaml(yaml, sourceName: 'custom.yaml');

      expect(result, isA<Err<CapabilityDescriptor>>());
      final error = (result as Err<CapabilityDescriptor>).error;
      expect(error, isA<SchemaError>());
      final schemaError = error as SchemaError;
      expect(schemaError.source, 'custom.yaml');
      expect(schemaError.issues.map((issue) => issue.path), containsAll(['id', 'version']));
      expect(schemaError.issues, hasLength(2));
      expect(schemaError.message, startsWith('custom.yaml: id: Invalid capability id'));
      expect(schemaError.message, endsWith('(+1 more)'));
    });

    test('uses a descriptive issue path for non-string mapping keys', () {
      final result = validator.parseYaml('1: value\n');

      expect(result, isA<Err<CapabilityDescriptor>>());
      final schemaError = (result as Err<CapabilityDescriptor>).error as SchemaError;
      expect(
        schemaError.issues,
        contains(
          predicate<ValidationIssue>(
            (issue) => issue.path == r'$' && issue.message.contains('Mapping keys must be strings'),
          ),
        ),
      );
    });

    test('validate accepts an already-decoded plain map', () {
      final result = validator.validate(<String, Object?>{
        'schemaVersion': 1,
        'id': 'auth',
        'version': 1,
        'parts': <String>['backend'],
        'provides': <String, Object?>{'ports': <String>[], 'events': <String>[]},
        'consumes': <String, Object?>{'ports': <String>[], 'events': <String>[]},
        'configKeys': <String>[],
        'permissions': <String>[],
        'tests': <String, Object?>{'backend': 'dart test'},
        'agent': <String, Object?>{
          'entryFiles': <String>['AGENT.md'],
          'budgetLines': 400,
        },
      });

      expect(result, isA<Ok<CapabilityDescriptor>>());
    });
  });
}
