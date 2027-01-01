/// Whether [path] is a safe repository-relative POSIX path.
///
/// Rejects leading slashes, backslashes, drive prefixes, empty segments,
/// `.`/`..` segments, and trailing slashes.
bool isSafeRelativePath(String path) {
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
