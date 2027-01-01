/// Identity and version of a capability, for example `auth@1`.
final class Capability {
  factory Capability({required String id, required int version}) {
    if (!_idPattern.hasMatch(id)) {
      throw ArgumentError.value(
        id,
        'id',
        'Must start with a lowercase letter and contain only lowercase letters, '
            'digits, and hyphens.',
      );
    }
    if (version < 1) {
      throw RangeError.value(version, 'version', 'Must be at least 1.');
    }
    return Capability._(id, version);
  }

  const Capability._(this.id, this.version);

  static final RegExp _idPattern = RegExp(r'^[a-z][a-z0-9-]*$');

  /// Lowercase capability identifier, for example `auth`.
  final String id;

  /// Capability version, at least 1.
  final int version;

  @override
  bool operator ==(Object other) =>
      other is Capability && other.id == id && other.version == version;

  @override
  int get hashCode => Object.hash(id, version);

  @override
  String toString() => '$id@$version';
}
