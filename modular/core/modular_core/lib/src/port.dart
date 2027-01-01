/// Versioned reference to a port contract, for example `AuthPort@1`.
final class Port {
  factory Port({required String name, required int version}) {
    if (!_namePattern.hasMatch(name)) {
      throw ArgumentError.value(
        name,
        'name',
        'Must start with an uppercase letter and contain only letters and digits.',
      );
    }
    if (version < 1) {
      throw RangeError.value(version, 'version', 'Must be at least 1.');
    }
    return Port._(name, version);
  }

  /// Parses a `Name@version` reference such as `AuthPort@1`.
  ///
  /// Throws a [FormatException] when [reference] is not a valid port
  /// reference.
  factory Port.parse(String reference) {
    final at = reference.indexOf('@');
    if (at <= 0 || at == reference.length - 1 || reference.indexOf('@', at + 1) != -1) {
      throw FormatException(
        'Invalid port reference "$reference". Expected Name@version, for example AuthPort@1.',
      );
    }
    final name = reference.substring(0, at);
    if (!_namePattern.hasMatch(name)) {
      throw FormatException(
        'Invalid port name "$name" in "$reference". Use PascalCase letters and digits '
        'starting with an uppercase letter.',
      );
    }
    final versionText = reference.substring(at + 1);
    final version = _versionPattern.hasMatch(versionText) ? int.tryParse(versionText) : null;
    if (version == null || version < 1) {
      throw FormatException(
        'Invalid port version "$versionText" in "$reference". Use a positive integer '
        'without leading zeros.',
      );
    }
    return Port._(name, version);
  }

  const Port._(this.name, this.version);

  static final RegExp _namePattern = RegExp(r'^[A-Z][A-Za-z0-9]*$');
  static final RegExp _versionPattern = RegExp(r'^[1-9][0-9]*$');

  /// PascalCase port name, for example `AuthPort`.
  final String name;

  /// Port version, at least 1.
  final int version;

  @override
  bool operator ==(Object other) => other is Port && other.name == name && other.version == version;

  @override
  int get hashCode => Object.hash(name, version);

  @override
  String toString() => '$name@$version';
}
