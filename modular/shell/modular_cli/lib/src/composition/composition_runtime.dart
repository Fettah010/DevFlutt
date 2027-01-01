/// Backend runtime transport selected by a composition.
enum CompositionRuntime {
  inProcess('in-process'),
  localHost('local-host'),
  remote('remote');

  const CompositionRuntime(this.wireName);

  /// The value used in `modular.yaml`.
  final String wireName;

  /// Parses a wire value, returning `null` when [value] is not a known runtime.
  static CompositionRuntime? tryParse(Object? value) {
    if (value is! String) {
      return null;
    }
    for (final runtime in values) {
      if (runtime.wireName == value) {
        return runtime;
      }
    }
    return null;
  }
}
