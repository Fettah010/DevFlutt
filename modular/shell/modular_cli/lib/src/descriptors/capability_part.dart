/// The independently deliverable parts of a capability.
enum CapabilityPart {
  contract('contract'),
  frontend('frontend'),
  backend('backend');

  const CapabilityPart(this.wireName);

  /// The value used in `capability.yaml`.
  final String wireName;

  /// Parses a wire value, returning `null` when [value] is not a known part.
  static CapabilityPart? tryParse(Object? value) {
    if (value is! String) {
      return null;
    }
    for (final part in values) {
      if (part.wireName == value) {
        return part;
      }
    }
    return null;
  }
}
