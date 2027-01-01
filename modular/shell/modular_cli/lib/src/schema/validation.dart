import 'package:modular_core/modular_core.dart';

/// A single actionable finding for a descriptor file.
final class ValidationIssue {
  const ValidationIssue(this.path, this.message);

  /// Location of the problem, for example `parts[1]` or `agent.entryFiles[0]`.
  final String path;

  /// What is wrong and how to fix it.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is ValidationIssue && other.path == path && other.message == message;

  @override
  int get hashCode => Object.hash(path, message);

  @override
  String toString() => '$path: $message';
}

/// Validation failure carrying every issue found in a descriptor file.
final class SchemaError extends AppError {
  SchemaError({required this.source, required List<ValidationIssue> issues})
    : issues = List<ValidationIssue>.unmodifiable(issues),
      super(code: 'schema_invalid', message: _summarize(source, issues));

  /// File or logical name of the invalid input.
  final String source;

  /// Every issue found, in document order.
  final List<ValidationIssue> issues;

  static String _summarize(String source, List<ValidationIssue> issues) {
    if (issues.isEmpty) {
      return '$source is invalid.';
    }
    final first = issues.first;
    final suffix = issues.length == 1 ? '' : ' (+${issues.length - 1} more)';
    return '$source: $first$suffix';
  }
}
