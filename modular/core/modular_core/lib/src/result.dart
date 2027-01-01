import 'app_error.dart';

/// Outcome of an operation that can fail with a typed [AppError].
///
/// A [Result] is always exactly one of [Ok] or [Err]. Sealed subtypes let
/// callers match exhaustively without sentinel values or thrown exceptions.
sealed class Result<T> {
  const Result();
}

/// Successful [Result] carrying [value].
final class Ok<T> extends Result<T> {
  const Ok(this.value);

  /// The produced value.
  final T value;

  @override
  bool operator ==(Object other) => other is Ok<T> && other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);

  @override
  String toString() => 'Ok($value)';
}

/// Failed [Result] carrying a typed [error].
final class Err<T> extends Result<T> {
  const Err(this.error);

  /// The typed failure.
  final AppError error;

  @override
  bool operator ==(Object other) => other is Err<T> && other.error == error;

  @override
  int get hashCode => Object.hash(runtimeType, error);

  @override
  String toString() => 'Err($error)';
}
