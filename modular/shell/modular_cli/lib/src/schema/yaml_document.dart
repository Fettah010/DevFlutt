import 'package:modular_core/modular_core.dart';
import 'package:yaml/yaml.dart';

import 'validation.dart';

/// Decodes one YAML descriptor document.
///
/// YAML syntax errors, including duplicate mapping keys, return a [SchemaError]
/// with the source location where available.
Result<Object?> loadYamlDocument(String source, {required String sourceName}) {
  try {
    return Ok<Object?>(loadYaml(source));
  } on YamlException catch (error) {
    final span = error.span;
    final location = span == null
        ? ''
        : ' at line ${span.start.line + 1}, column ${span.start.column + 1}';
    return Err<Object?>(
      SchemaError(
        source: sourceName,
        issues: [
          ValidationIssue(
            r'$',
            'Invalid YAML$location: ${error.message}. Fix the YAML syntax and try again.',
          ),
        ],
      ),
    );
  }
}
