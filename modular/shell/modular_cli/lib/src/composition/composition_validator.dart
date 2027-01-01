import 'package:modular_core/modular_core.dart';
import 'package:yaml/yaml.dart' show YamlList, YamlMap;

import '../descriptors/capability_part.dart';
import '../schema/relative_path.dart';
import '../schema/validation.dart';
import '../schema/yaml_document.dart';
import 'part_source.dart';
import 'composition_runtime.dart';
import 'modular_composition.dart';

/// Parses and validates `modular.yaml` composition descriptors.
///
/// The validator enforces the shape documented in
/// `modular/schemas/modular.schema.json` plus descriptor-level invariants:
/// unique capability ids, a contract source for every capability, and strict
/// source unions (`path`, `git`, `hosted`). It performs no file-system access,
/// network access, source resolution, or writes.
final class CompositionValidator {
  const CompositionValidator();

  /// Descriptor version understood by this validator.
  static const int supportedSchemaVersion = 1;

  /// Fields every composition descriptor must contain.
  static const List<String> requiredFields = <String>[
    'schemaVersion',
    'composition',
    'capabilities',
    'runtime',
  ];

  /// Fields a composition descriptor may contain.
  static const List<String> knownFields = requiredFields;

  /// Source kinds allowed for a capability part.
  static const List<String> sourceKinds = <String>['path', 'git', 'hosted'];

  /// Fields allowed for each source kind (including `source`).
  static const Map<String, List<String>> sourceFields = <String, List<String>>{
    'path': <String>['source', 'ref', 'version'],
    'git': <String>['source', 'url', 'ref', 'version'],
    'hosted': <String>['source', 'package', 'version'],
  };

  /// Fields required for each source kind (including `source`).
  static const Map<String, List<String>> requiredSourceFields = <String, List<String>>{
    'path': <String>['source', 'ref'],
    'git': <String>['source', 'url', 'ref'],
    'hosted': <String>['source', 'package', 'version'],
  };

  /// Capability fields allowed in a composition entry.
  static const List<String> capabilityFields = <String>[
    'id',
    ...<String>['contract', 'frontend', 'backend'],
  ];

  static final RegExp _idPattern = RegExp(r'^[a-z][a-z0-9-]*$');
  static final RegExp _packagePattern = RegExp(r'^[a-z][a-z0-9_]*$');
  static final RegExp _semverPattern = RegExp(
    r'^[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$',
  );
  static final RegExp _scpGitUrlPattern = RegExp(r'^[A-Za-z0-9._-]+@[A-Za-z0-9.-]+:[^\s]+$');
  static final RegExp _whitespacePattern = RegExp(r'\s');

  /// Parses [source] as YAML and validates the composition descriptor.
  Result<ModularComposition> parseYaml(String source, {String sourceName = 'modular.yaml'}) {
    final document = loadYamlDocument(source, sourceName: sourceName);
    return switch (document) {
      Ok(:final value) => validate(value, sourceName: sourceName),
      Err(:final error) => Err<ModularComposition>(error),
    };
  }

  /// Validates an already-decoded YAML [document].
  Result<ModularComposition> validate(Object? document, {String sourceName = 'modular.yaml'}) {
    final map = _asMap(document);
    if (map == null) {
      return _failure(sourceName, [
        const ValidationIssue(
          r'$',
          'Expected a YAML mapping of composition fields. Start with key: value lines '
              'as shown in modular/schemas/modular.schema.json.',
        ),
      ]);
    }

    final issues = <ValidationIssue>[];
    _checkKeys(map, '', requiredFields, knownFields, issues);

    if (map.containsKey('schemaVersion')) {
      _checkSchemaVersion(map['schemaVersion'], issues);
    }
    if (map.containsKey('composition')) {
      _checkCompositionId(map['composition'], issues);
    }
    if (map.containsKey('runtime')) {
      _checkRuntime(map['runtime'], issues);
    }
    final capabilities = map.containsKey('capabilities')
        ? _validateCapabilities(map['capabilities'], issues)
        : null;

    if (issues.isNotEmpty) {
      return _failure(sourceName, issues);
    }

    return Ok<ModularComposition>(
      ModularComposition(
        schemaVersion: map['schemaVersion']! as int,
        composition: map['composition']! as String,
        capabilities: capabilities!,
        runtime: CompositionRuntime.tryParse(map['runtime'])!,
      ),
    );
  }

  Result<ModularComposition> _failure(String sourceName, List<ValidationIssue> issues) {
    return Err<ModularComposition>(SchemaError(source: sourceName, issues: issues));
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

  void _checkCompositionId(Object? value, List<ValidationIssue> issues) {
    if (value is! String || !_idPattern.hasMatch(value)) {
      issues.add(
        ValidationIssue(
          'composition',
          'Invalid composition id ${_describe(value)}. Use lowercase letters, digits, and '
              'hyphens starting with a letter, for example shop.',
        ),
      );
    }
  }

  void _checkRuntime(Object? value, List<ValidationIssue> issues) {
    if (CompositionRuntime.tryParse(value) != null) {
      return;
    }
    final allowed = [for (final runtime in CompositionRuntime.values) runtime.wireName];
    issues.add(
      ValidationIssue(
        'runtime',
        'Invalid runtime ${_describe(value)}. Use one of: ${allowed.join(', ')}. '
            'For example runtime: local-host.',
      ),
    );
  }

  List<CapabilityComposition>? _validateCapabilities(Object? value, List<ValidationIssue> issues) {
    final before = issues.length;
    final list = _asList(value);
    if (list == null) {
      issues.add(
        ValidationIssue(
          'capabilities',
          'Expected a non-empty list of capability entries, found ${_typeName(value)}. '
              'Add at least one entry with id and part sources.',
        ),
      );
      return null;
    }
    if (list.isEmpty) {
      issues.add(
        const ValidationIssue(
          'capabilities',
          'capabilities must list at least one capability. Add an entry with id and at least '
              'a contract source.',
        ),
      );
      return null;
    }

    final capabilities = <CapabilityComposition>[];
    final seenIds = <String>{};
    for (var index = 0; index < list.length; index++) {
      final path = 'capabilities[$index]';
      final entry = _asMap(list[index]);
      if (entry == null) {
        issues.add(
          ValidationIssue(
            path,
            'Expected a mapping with id and part sources (contract, frontend, backend), found '
            '${_typeName(list[index])}. Example: { id: auth, contract: { source: path, ref: '
            'capabilities/auth/contract } }.',
          ),
        );
        continue;
      }
      final id = entry['id'];
      var duplicate = false;
      if (id is String && !seenIds.add(id)) {
        duplicate = true;
        issues.add(
          ValidationIssue(
            '$path.id',
            'Duplicate capability id "$id". List each capability once in capabilities.',
          ),
        );
      }
      final entryBefore = issues.length;
      final capability = _validateCapability(entry, path, issues);
      if (!duplicate && issues.length == entryBefore && capability != null) {
        capabilities.add(capability);
      }
    }
    return issues.length == before ? capabilities : null;
  }

  CapabilityComposition? _validateCapability(
    Map<Object?, Object?> map,
    String path,
    List<ValidationIssue> issues,
  ) {
    final before = issues.length;
    _checkPartKeys(map, path, issues);

    final id = map['id'];
    if (map.containsKey('id') && (id is! String || !_idPattern.hasMatch(id))) {
      issues.add(
        ValidationIssue(
          '$path.id',
          'Invalid capability id ${_describe(id)}. Use lowercase letters, digits, and hyphens '
              'starting with a letter, for example auth.',
        ),
      );
    }

    if (!map.containsKey('contract')) {
      issues.add(
        ValidationIssue(
          '$path.contract',
          'Missing required part "contract". Every capability composition includes a contract '
              'source, for example contract: { source: path, ref: capabilities/auth/contract }.',
        ),
      );
    }

    final parts = <CapabilityPart, PartSource>{};
    for (final part in CapabilityPart.values) {
      final key = part.wireName;
      if (!map.containsKey(key)) {
        continue;
      }
      final source = _validateSource(map[key], '$path.$key', issues);
      if (source != null) {
        parts[part] = source;
      }
    }

    if (issues.length != before || id is! String) {
      return null;
    }
    return CapabilityComposition(id: id, parts: parts);
  }

  void _checkPartKeys(Map<Object?, Object?> map, String path, List<ValidationIssue> issues) {
    for (final key in map.keys) {
      if (key is! String) {
        issues.add(
          ValidationIssue(
            path,
            'Mapping keys must be strings, found ${_describe(key)}. Rename the key to a field '
            'name.',
          ),
        );
        continue;
      }
      if (key == 'id') {
        continue;
      }
      if (!capabilityFields.contains(key)) {
        final allowed = capabilityFields.join(', ');
        issues.add(
          ValidationIssue(
            '$path.$key',
            'Unknown field "$key". Allowed fields: $allowed. Use contract, frontend, or '
                'backend for part sources and remove extra fields.',
          ),
        );
      }
    }
    if (!map.containsKey('id')) {
      issues.add(
        ValidationIssue(
          '$path.id',
          'Missing required field "id". Add the capability id, matching its capability.yaml id.',
        ),
      );
    }
  }

  PartSource? _validateSource(Object? value, String path, List<ValidationIssue> issues) {
    final before = issues.length;
    final map = _asMap(value);
    if (map == null) {
      issues.add(
        ValidationIssue(
          path,
          'Expected a source mapping with source: path, git, or hosted, found '
          '${_typeName(value)}. Example: { source: path, ref: capabilities/auth/contract }.',
        ),
      );
      return null;
    }

    final kind = map['source'];
    if (kind is! String) {
      if (kind == null) {
        issues.add(
          ValidationIssue(
            '$path.source',
            'Missing required field "source". Declare source: path (ref), git (url, ref), or '
                'hosted (package, version).',
          ),
        );
      } else {
        issues.add(
          ValidationIssue(
            '$path.source',
            'Expected source to be a string (path, git, or hosted), found ${_typeName(kind)}. '
                'Declare source: path, git, or hosted.',
          ),
        );
      }
      return null;
    }
    if (!sourceKinds.contains(kind)) {
      issues.add(
        ValidationIssue(
          '$path.source',
          'Unknown source "$kind". Use one of: ${sourceKinds.join(', ')}.',
        ),
      );
      return null;
    }

    final required = requiredSourceFields[kind]!;
    final allowed = sourceFields[kind]!;
    _checkSourceKeys(map, path, kind, required, allowed, issues);

    PartSource? source;
    switch (kind) {
      case 'path':
        final ref = map['ref'];
        var refValid = false;
        if (ref is! String || !isSafeRelativePath(ref)) {
          issues.add(
            ValidationIssue(
              '$path.ref',
              'Invalid path ref ${_describe(ref)}. Use a repository-relative POSIX path such as '
                  'capabilities/auth/contract; no leading slash, backslash, drive, "." or ".." '
                  'segments, or trailing slash.',
            ),
          );
        } else {
          refValid = true;
        }
        final version = _validateOptionalVersion(map, path, issues);
        if (refValid) {
          source = PathPartSource(ref: ref as String, version: version);
        }
      case 'git':
        final url = map['url'];
        if (url is! String || !_isGitUrl(url)) {
          issues.add(
            ValidationIssue(
              '$path.url',
              'Invalid git url ${_describe(url)}. Use https://, ssh://, git://, file://, or '
                  'user@host:path without whitespace.',
            ),
          );
        }
        final ref = map['ref'];
        if (ref is! String || ref.isEmpty || _whitespacePattern.hasMatch(ref)) {
          issues.add(
            ValidationIssue(
              '$path.ref',
              'Invalid git ref ${_describe(ref)}. Use a non-empty tag, branch, or commit without '
                  'whitespace, for example v1.2.0.',
            ),
          );
        }
        final version = _validateOptionalVersion(map, path, issues);
        if (url is String &&
            _isGitUrl(url) &&
            ref is String &&
            ref.isNotEmpty &&
            !_whitespacePattern.hasMatch(ref)) {
          source = GitPartSource(url: url, ref: ref, version: version);
        }
      case 'hosted':
        final package = map['package'];
        if (package is! String || !_packagePattern.hasMatch(package)) {
          issues.add(
            ValidationIssue(
              '$path.package',
              'Invalid hosted package name ${_describe(package)}. Use a Dart package name of '
                  'lowercase letters, digits, and underscores starting with a letter, for example '
                  'auth_rest.',
            ),
          );
        }
        final version = map['version'];
        if (version is! String || !_semverPattern.hasMatch(version)) {
          issues.add(
            ValidationIssue(
              '$path.version',
              'Invalid hosted version ${_describe(version)}. Use a pinned pub version string '
                  'such as 1.0.0 (no ranges or carets).',
            ),
          );
        }
        if (package is String &&
            _packagePattern.hasMatch(package) &&
            version is String &&
            _semverPattern.hasMatch(version)) {
          source = HostedPartSource(package: package, version: version);
        }
    }

    return issues.length == before ? source : null;
  }

  int? _validateOptionalVersion(
    Map<Object?, Object?> map,
    String path,
    List<ValidationIssue> issues,
  ) {
    if (!map.containsKey('version')) {
      return null;
    }
    final version = map['version'];
    if (version is! int) {
      issues.add(
        ValidationIssue(
          '$path.version',
          'Expected an integer version >= 1, found ${_typeName(version)} '
              '(${_describe(version)}). Use a whole number such as 1, or remove the field.',
        ),
      );
      return null;
    }
    if (version < 1) {
      issues.add(
        ValidationIssue(
          '$path.version',
          'Invalid version $version. Use an integer >= 1, or remove the field.',
        ),
      );
      return null;
    }
    return version;
  }

  void _checkSourceKeys(
    Map<Object?, Object?> map,
    String path,
    String kind,
    List<String> required,
    List<String> allowed,
    List<ValidationIssue> issues,
  ) {
    for (final key in map.keys) {
      if (key is! String) {
        issues.add(
          ValidationIssue(
            path,
            'Mapping keys must be strings, found ${_describe(key)}. Rename the key to a field '
            'name.',
          ),
        );
        continue;
      }
      if (!allowed.contains(key)) {
        issues.add(
          ValidationIssue(
            '$path.$key',
            'Unknown field "$key" for source "$kind". Allowed fields: ${allowed.join(', ')}. '
                'Remove it or use the correct source kind.',
          ),
        );
      }
    }
    for (final field in required) {
      if (!map.containsKey(field)) {
        final example = switch (kind) {
          'path' => 'ref: capabilities/auth/contract',
          'git' => 'url: https://..., ref: v1.0.0',
          _ => 'package: auth_rest, version: 1.0.0',
        };
        issues.add(
          ValidationIssue(
            '$path.$field',
            'Missing required field "$field" for source "$kind". Add it as described in '
                'modular/schemas/modular.schema.json (for example $example).',
          ),
        );
      }
    }
  }

  bool _isGitUrl(String value) {
    if (value.isEmpty || _whitespacePattern.hasMatch(value)) {
      return false;
    }
    if (_scpGitUrlPattern.hasMatch(value)) {
      return true;
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) {
      return false;
    }
    const schemes = <String>{'https', 'http', 'ssh', 'git', 'file'};
    if (!schemes.contains(uri.scheme)) {
      return false;
    }
    return uri.scheme == 'file' ? uri.path.isNotEmpty : uri.host.isNotEmpty;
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
            'Mapping keys must be strings, found ${_describe(key)}. Rename the key to a field '
            'name.',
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
            'modular/schemas/modular.schema.json.',
          ),
        );
      }
    }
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
