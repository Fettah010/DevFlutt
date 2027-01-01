import 'package:modular_core/modular_core.dart';
import 'package:yaml/yaml.dart' show YamlList, YamlMap;

import '../schema/validation.dart';
import '../schema/yaml_document.dart';
import 'capability_descriptor.dart';
import 'capability_part.dart';

/// Parses and validates `capability.yaml` descriptors.
///
/// The validator enforces the shape documented in
/// `modular/schemas/capability.schema.json` plus descriptor-level rules that
/// JSON Schema cannot express (for example, one test command per declared
/// part). It performs no file-system access, network access, or writes.
final class CapabilityDescriptorValidator {
  const CapabilityDescriptorValidator();

  /// Descriptor version understood by this validator.
  static const int supportedSchemaVersion = 1;

  /// Fields every capability descriptor must contain.
  static const List<String> requiredFields = <String>[
    'schemaVersion',
    'id',
    'version',
    'parts',
    'provides',
    'consumes',
    'configKeys',
    'permissions',
    'tests',
    'agent',
  ];

  /// Fields a capability descriptor may contain.
  static const List<String> knownFields = requiredFields;

  static final RegExp _idPattern = RegExp(r'^[a-z][a-z0-9-]*$');
  static final RegExp _eventPattern = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*@[1-9][0-9]*$');
  static final RegExp _configKeyPattern = RegExp(r'^[A-Z][A-Z0-9_]*$');
  static final RegExp _whitespacePattern = RegExp(r'\s');

  /// Parses [source] as YAML and validates the capability descriptor.
  Result<CapabilityDescriptor> parseYaml(String source, {String sourceName = 'capability.yaml'}) {
    final document = loadYamlDocument(source, sourceName: sourceName);
    return switch (document) {
      Ok(:final value) => validate(value, sourceName: sourceName),
      Err(:final error) => Err<CapabilityDescriptor>(error),
    };
  }

  /// Validates an already-decoded YAML [document].
  Result<CapabilityDescriptor> validate(Object? document, {String sourceName = 'capability.yaml'}) {
    final map = _asMap(document);
    if (map == null) {
      return _failure(sourceName, [
        const ValidationIssue(
          r'$',
          'Expected a YAML mapping of capability descriptor fields. Start with key: value lines '
              'as shown in modular/schemas/capability.schema.json.',
        ),
      ]);
    }

    final issues = <ValidationIssue>[];
    _checkKeys(map, '', requiredFields, knownFields, issues);

    if (map.containsKey('schemaVersion')) {
      _checkSchemaVersion(map['schemaVersion'], issues);
    }
    if (map.containsKey('id')) {
      _checkId(map['id'], issues);
    }
    if (map.containsKey('version')) {
      _checkVersion(map['version'], issues);
    }

    final parts = <CapabilityPart>[];
    var partsValid = false;
    if (map.containsKey('parts')) {
      final before = issues.length;
      _collectParts(map['parts'], parts, issues);
      partsValid = issues.length == before;
    }

    final provides = map.containsKey('provides')
        ? _validateSurface(map['provides'], 'provides', issues)
        : null;
    final consumes = map.containsKey('consumes')
        ? _validateSurface(map['consumes'], 'consumes', issues)
        : null;
    final configKeys = map.containsKey('configKeys')
        ? _validateConfigKeys(map['configKeys'], issues)
        : null;
    final permissions = map.containsKey('permissions')
        ? _validatePermissions(map['permissions'], issues)
        : null;
    final tests = map.containsKey('tests')
        ? _validateTests(map['tests'], parts.toSet(), partsValid, issues)
        : null;
    final agent = map.containsKey('agent') ? _validateAgent(map['agent'], issues) : null;

    if (issues.isNotEmpty) {
      return _failure(sourceName, issues);
    }

    return Ok<CapabilityDescriptor>(
      CapabilityDescriptor(
        schemaVersion: map['schemaVersion']! as int,
        capability: Capability(id: map['id']! as String, version: map['version']! as int),
        parts: parts.toSet(),
        provides: provides!,
        consumes: consumes!,
        configKeys: configKeys!,
        permissions: permissions!,
        tests: tests!,
        agent: agent!,
      ),
    );
  }

  Result<CapabilityDescriptor> _failure(String sourceName, List<ValidationIssue> issues) {
    return Err<CapabilityDescriptor>(SchemaError(source: sourceName, issues: issues));
  }

  void _checkSchemaVersion(Object? value, List<ValidationIssue> issues) {
    if (value is! int) {
      issues.add(
        ValidationIssue(
          'schemaVersion',
          'Expected integer schemaVersion $supportedSchemaVersion, found ${_typeName(value)} '
              '(${_describe(value)}). Set schemaVersion: $supportedSchemaVersion.',
        ),
      );
      return;
    }
    if (value != supportedSchemaVersion) {
      issues.add(
        ValidationIssue(
          'schemaVersion',
          'Unsupported schemaVersion $value. This validator supports $supportedSchemaVersion. '
              'Set schemaVersion: $supportedSchemaVersion or upgrade the validator.',
        ),
      );
    }
  }

  void _checkId(Object? value, List<ValidationIssue> issues) {
    if (value is! String || !_idPattern.hasMatch(value)) {
      issues.add(
        ValidationIssue(
          'id',
          'Invalid capability id ${_describe(value)}. Use lowercase letters, digits, and hyphens '
              'starting with a letter, for example auth.',
        ),
      );
    }
  }

  void _checkVersion(Object? value, List<ValidationIssue> issues) {
    if (value is! int) {
      issues.add(
        ValidationIssue(
          'version',
          'Expected an integer version, found ${_typeName(value)} (${_describe(value)}). '
              'Use a whole number >= 1, for example version: 1.',
        ),
      );
      return;
    }
    if (value < 1) {
      issues.add(ValidationIssue('version', 'Invalid version $value. Use an integer >= 1.'));
    }
  }

  void _collectParts(Object? value, List<CapabilityPart> parts, List<ValidationIssue> issues) {
    final list = _asList(value);
    if (list == null) {
      issues.add(
        ValidationIssue(
          'parts',
          'Expected a non-empty list of parts (contract, frontend, backend), found '
              '${_typeName(value)}. Example: parts: [contract, frontend].',
        ),
      );
      return;
    }
    if (list.isEmpty) {
      issues.add(
        const ValidationIssue(
          'parts',
          'parts must list at least one of contract, frontend, backend. Add the parts this '
              'capability ships.',
        ),
      );
      return;
    }
    final seen = <CapabilityPart>{};
    for (var index = 0; index < list.length; index++) {
      final item = list[index];
      final part = CapabilityPart.tryParse(item);
      if (part == null) {
        issues.add(
          ValidationIssue(
            'parts[$index]',
            'Invalid part ${_describe(item)}. Use one of: contract, frontend, backend.',
          ),
        );
        continue;
      }
      if (!seen.add(part)) {
        issues.add(
          ValidationIssue(
            'parts[$index]',
            'Duplicate part "${part.wireName}". List each part once.',
          ),
        );
        continue;
      }
      parts.add(part);
    }
  }

  CapabilitySurface? _validateSurface(Object? value, String path, List<ValidationIssue> issues) {
    final before = issues.length;
    final map = _asMap(value);
    if (map == null) {
      issues.add(
        ValidationIssue(
          path,
          'Expected a mapping with ports and events lists, found ${_typeName(value)}. '
          'Use ports: [] and events: [] when either is empty.',
        ),
      );
      return null;
    }
    _checkKeys(map, path, const ['ports', 'events'], const ['ports', 'events'], issues);
    final ports = map.containsKey('ports')
        ? _validatePorts(map['ports'], '$path.ports', issues)
        : null;
    final events = map.containsKey('events')
        ? _validateEvents(map['events'], '$path.events', issues)
        : null;
    if (issues.length != before || ports == null || events == null) {
      return null;
    }
    return CapabilitySurface(ports: ports, events: events);
  }

  List<Port>? _validatePorts(Object? value, String path, List<ValidationIssue> issues) {
    final before = issues.length;
    final list = _asList(value);
    if (list == null) {
      issues.add(
        ValidationIssue(
          path,
          'Expected a list of port references (Name@version), found ${_typeName(value)}. '
          'Use $path: [] when none are needed.',
        ),
      );
      return null;
    }
    final ports = <Port>[];
    final seen = <Port>{};
    for (var index = 0; index < list.length; index++) {
      final item = list[index];
      if (item is! String) {
        issues.add(
          ValidationIssue(
            '$path[$index]',
            'Expected a port reference string, found ${_typeName(item)}. '
                'Use Name@version, for example AuthPort@1.',
          ),
        );
        continue;
      }
      try {
        final port = Port.parse(item);
        if (!seen.add(port)) {
          issues.add(
            ValidationIssue(
              '$path[$index]',
              'Duplicate port reference "$item". List each port once.',
            ),
          );
          continue;
        }
        ports.add(port);
      } on FormatException catch (error) {
        issues.add(
          ValidationIssue('$path[$index]', '${error.message} Fix the value or remove the entry.'),
        );
      }
    }
    return issues.length == before ? ports : null;
  }

  List<String>? _validateEvents(Object? value, String path, List<ValidationIssue> issues) {
    final before = issues.length;
    final list = _asList(value);
    if (list == null) {
      issues.add(
        ValidationIssue(
          path,
          'Expected a list of event topics, found ${_typeName(value)}. '
          'Use $path: [] when none are needed.',
        ),
      );
      return null;
    }
    final events = <String>[];
    final seen = <String>{};
    for (var index = 0; index < list.length; index++) {
      final item = list[index];
      if (item is! String || !_eventPattern.hasMatch(item)) {
        issues.add(
          ValidationIssue(
            '$path[$index]',
            'Invalid event topic ${_describe(item)}. Use lowercase dotted segments with a version, '
                'for example session.signed_in@1.',
          ),
        );
        continue;
      }
      if (!seen.add(item)) {
        issues.add(
          ValidationIssue('$path[$index]', 'Duplicate event topic "$item". List each topic once.'),
        );
        continue;
      }
      events.add(item);
    }
    return issues.length == before ? events : null;
  }

  List<String>? _validateConfigKeys(Object? value, List<ValidationIssue> issues) {
    final before = issues.length;
    final list = _asList(value);
    if (list == null) {
      issues.add(
        ValidationIssue(
          'configKeys',
          'Expected a list of configuration keys, found ${_typeName(value)}. '
              'Use configKeys: [] when none are needed.',
        ),
      );
      return null;
    }
    final keys = <String>[];
    final seen = <String>{};
    for (var index = 0; index < list.length; index++) {
      final item = list[index];
      if (item is! String || !_configKeyPattern.hasMatch(item)) {
        issues.add(
          ValidationIssue(
            'configKeys[$index]',
            'Invalid config key ${_describe(item)}. Use uppercase letters, digits, and underscores, '
                'for example AUTH_BASE_URL.',
          ),
        );
        continue;
      }
      if (!seen.add(item)) {
        issues.add(
          ValidationIssue(
            'configKeys[$index]',
            'Duplicate config key "$item". List each key once.',
          ),
        );
        continue;
      }
      keys.add(item);
    }
    return issues.length == before ? keys : null;
  }

  List<String>? _validatePermissions(Object? value, List<ValidationIssue> issues) {
    final before = issues.length;
    final list = _asList(value);
    if (list == null) {
      issues.add(
        ValidationIssue(
          'permissions',
          'Expected a list of permission names, found ${_typeName(value)}. '
              'Use permissions: [] when none are needed.',
        ),
      );
      return null;
    }
    final permissions = <String>[];
    final seen = <String>{};
    for (var index = 0; index < list.length; index++) {
      final item = list[index];
      if (item is! String || item.isEmpty || _whitespacePattern.hasMatch(item)) {
        issues.add(
          ValidationIssue(
            'permissions[$index]',
            'Invalid permission ${_describe(item)}. Use a non-empty permission name without '
                'whitespace, for example android.permission.POST_NOTIFICATIONS.',
          ),
        );
        continue;
      }
      if (!seen.add(item)) {
        issues.add(
          ValidationIssue(
            'permissions[$index]',
            'Duplicate permission "$item". List each permission once.',
          ),
        );
        continue;
      }
      permissions.add(item);
    }
    return issues.length == before ? permissions : null;
  }

  Map<CapabilityPart, String>? _validateTests(
    Object? value,
    Set<CapabilityPart> declaredParts,
    bool partsValid,
    List<ValidationIssue> issues,
  ) {
    final before = issues.length;
    final map = _asMap(value);
    if (map == null) {
      issues.add(
        ValidationIssue(
          'tests',
          'Expected a mapping from capability parts to test commands, found ${_typeName(value)}. '
              'Add one command per declared part, for example tests: {contract: dart test}.',
        ),
      );
      return null;
    }
    final allowedParts = [for (final part in CapabilityPart.values) part.wireName];
    _checkKeys(map, 'tests', const [], allowedParts, issues);

    final commands = <CapabilityPart, String>{};
    for (final entry in map.entries) {
      final key = entry.key;
      if (key is! String) {
        continue;
      }
      final part = CapabilityPart.tryParse(key);
      if (part == null) {
        continue;
      }
      final command = entry.value;
      if (command is! String || command.trim().isEmpty) {
        issues.add(
          ValidationIssue(
            'tests.$key',
            'Test command for "$key" must be a non-empty string, found ${_describe(command)}. '
                'Provide the command that runs this part\'s tests.',
          ),
        );
        continue;
      }
      commands[part] = command;
    }

    if (partsValid) {
      for (final part in declaredParts) {
        if (!map.containsKey(part.wireName)) {
          issues.add(
            ValidationIssue(
              'tests.${part.wireName}',
              'Missing test command for declared part "${part.wireName}". Add '
                  'tests.${part.wireName} with the command that runs its tests, or remove the part '
                  'from parts.',
            ),
          );
        }
      }
      for (final part in commands.keys) {
        if (!declaredParts.contains(part)) {
          issues.add(
            ValidationIssue(
              'tests.${part.wireName}',
              'Test command declared for "${part.wireName}" which is not in parts. Add '
                  '"${part.wireName}" to parts or remove this test command.',
            ),
          );
        }
      }
    }
    return issues.length == before ? commands : null;
  }

  AgentDescriptor? _validateAgent(Object? value, List<ValidationIssue> issues) {
    final before = issues.length;
    final map = _asMap(value);
    if (map == null) {
      issues.add(
        ValidationIssue(
          'agent',
          'Expected a mapping with entryFiles and budgetLines, found ${_typeName(value)}. '
              'Add the files an agent should read first and a proposed line budget.',
        ),
      );
      return null;
    }
    _checkKeys(
      map,
      'agent',
      const ['entryFiles', 'budgetLines'],
      const ['entryFiles', 'budgetLines'],
      issues,
    );

    final entryFiles = <String>[];
    if (map.containsKey('entryFiles')) {
      final list = _asList(map['entryFiles']);
      if (list == null) {
        issues.add(
          ValidationIssue(
            'agent.entryFiles',
            'Expected a non-empty list of repository-relative paths, found '
                '${_typeName(map['entryFiles'])}. Example: entryFiles: [capability.yaml, AGENT.md].',
          ),
        );
      } else if (list.isEmpty) {
        issues.add(
          const ValidationIssue(
            'agent.entryFiles',
            'entryFiles must list at least one path, for example capability.yaml or AGENT.md.',
          ),
        );
      } else {
        final seen = <String>{};
        for (var index = 0; index < list.length; index++) {
          final item = list[index];
          if (item is! String || !_isSafeRelativePath(item)) {
            issues.add(
              ValidationIssue(
                'agent.entryFiles[$index]',
                'Invalid entry file ${_describe(item)}. Use a repository-relative POSIX path such '
                    'as capability.yaml, AGENT.md, or contract/lib; no leading slash, backslash, '
                    'drive, "." or ".." segments.',
              ),
            );
            continue;
          }
          if (!seen.add(item)) {
            issues.add(
              ValidationIssue(
                'agent.entryFiles[$index]',
                'Duplicate entry file "$item". List each path once.',
              ),
            );
            continue;
          }
          entryFiles.add(item);
        }
      }
    }

    var budgetLines = 0;
    if (map.containsKey('budgetLines')) {
      final budget = map['budgetLines'];
      if (budget is! int) {
        issues.add(
          ValidationIssue(
            'agent.budgetLines',
            'Expected an integer budgetLines >= 1, found ${_typeName(budget)} '
                '(${_describe(budget)}). Use a proposed line budget such as 1800.',
          ),
        );
      } else if (budget < 1) {
        issues.add(
          ValidationIssue('agent.budgetLines', 'Invalid budgetLines $budget. Use an integer >= 1.'),
        );
      } else {
        budgetLines = budget;
      }
    }

    if (issues.length != before) {
      return null;
    }
    return AgentDescriptor(entryFiles: entryFiles, budgetLines: budgetLines);
  }

  void _checkKeys(
    Map<Object?, Object?> map,
    String path,
    List<String> required,
    List<String> allowed,
    List<ValidationIssue> issues,
  ) {
    for (final key in map.keys) {
      if (key is! String) {
        issues.add(
          ValidationIssue(
            path.isEmpty ? r'$' : path,
            'Mapping keys must be strings, found ${_describe(key)}. Rename the key to a field name.',
          ),
        );
        continue;
      }
      if (!allowed.contains(key)) {
        issues.add(
          ValidationIssue(
            _join(path, key),
            'Unknown field "$key". Allowed fields: ${allowed.join(', ')}. Remove it or fix the '
            'spelling.',
          ),
        );
      }
    }
    for (final field in required) {
      if (!map.containsKey(field)) {
        issues.add(
          ValidationIssue(
            _join(path, field),
            'Missing required field "$field". Add "$field" as described in '
            'modular/schemas/capability.schema.json.',
          ),
        );
      }
    }
  }

  bool _isSafeRelativePath(String path) {
    if (path.isEmpty || path.startsWith('/') || path.contains(r'\') || path.contains(':')) {
      return false;
    }
    for (final segment in path.split('/')) {
      if (segment.isEmpty || segment == '.' || segment == '..') {
        return false;
      }
    }
    return true;
  }

  static String _join(String parent, String child) => parent.isEmpty ? child : '$parent.$child';

  static Map<Object?, Object?>? _asMap(Object? value) {
    if (value is YamlMap) {
      return value;
    }
    if (value is Map<Object?, Object?>) {
      return value;
    }
    return null;
  }

  static List<Object?>? _asList(Object? value) {
    if (value is YamlList) {
      return value;
    }
    if (value is List<Object?>) {
      return value;
    }
    return null;
  }

  static String _typeName(Object? value) {
    if (value == null) {
      return 'null';
    }
    if (value is String) {
      return 'string';
    }
    if (value is bool) {
      return 'boolean';
    }
    if (value is int) {
      return 'integer';
    }
    if (value is double) {
      return 'number';
    }
    if (value is Map<Object?, Object?>) {
      return 'mapping';
    }
    if (value is List<Object?>) {
      return 'list';
    }
    return value.runtimeType.toString();
  }

  static String _describe(Object? value) {
    if (value == null) {
      return 'null';
    }
    if (value is String) {
      return '"$value"';
    }
    return '$value';
  }
}
