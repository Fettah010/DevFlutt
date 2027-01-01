/// Where a capability part's package comes from, as declared in `modular.yaml`.
sealed class PartSource {
  const PartSource();

  /// The `source` discriminator value.
  String get kind;
}

/// A package in a repository-relative directory.
final class PathPartSource extends PartSource {
  const PathPartSource({required this.ref, this.version});

  /// Repository-relative POSIX path to the package directory.
  final String ref;

  /// Optional capability/contract version pinned by this composition.
  final int? version;

  @override
  String get kind => 'path';

  @override
  bool operator ==(Object other) =>
      other is PathPartSource && other.ref == ref && other.version == version;

  @override
  int get hashCode => Object.hash(kind, ref, version);
}

/// A package fetched from a Git repository at a pinned ref.
final class GitPartSource extends PartSource {
  const GitPartSource({required this.url, required this.ref, this.version});

  /// Repository URL (`https://`, `ssh://`, `git://`, `file://`, or scp-like).
  final String url;

  /// Tag, branch, or commit to check out.
  final String ref;

  /// Optional capability/contract version pinned by this composition.
  final int? version;

  @override
  String get kind => 'git';

  @override
  bool operator ==(Object other) =>
      other is GitPartSource && other.url == url && other.ref == ref && other.version == version;

  @override
  int get hashCode => Object.hash(kind, url, ref, version);
}

/// A package resolved from the Dart hosted package repository.
final class HostedPartSource extends PartSource {
  const HostedPartSource({required this.package, required this.version});

  /// Pub package name.
  final String package;

  /// Pinned pub package version.
  final String version;

  @override
  String get kind => 'hosted';

  @override
  bool operator ==(Object other) =>
      other is HostedPartSource && other.package == package && other.version == version;

  @override
  int get hashCode => Object.hash(kind, package, version);
}
