/// Base class for typed application errors carried by [Result].
///
/// Capabilities extend this class with their own error variants and domain
/// fields. The base provides a stable machine-readable [code] and a
/// human-readable [message]; concrete subclasses define equality when they add
/// fields.
base class AppError {
  const AppError({required this.code, required this.message});

  /// Stable, machine-readable identifier for this failure class.
  final String code;

  /// Human-readable description of the failure.
  final String message;

  @override
  String toString() => '$runtimeType($code): $message';
}
