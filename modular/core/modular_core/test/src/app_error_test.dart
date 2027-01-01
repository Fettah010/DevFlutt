import 'package:modular_core/modular_core.dart';
import 'package:test/test.dart';

final class _ValidationError extends AppError {
  const _ValidationError(this.field)
    : super(code: 'validation_failed', message: 'A field is invalid');

  final String field;

  @override
  bool operator ==(Object other) => other is _ValidationError && other.field == field;

  @override
  int get hashCode => Object.hash(runtimeType, field);
}

void main() {
  group('AppError', () {
    test('exposes a stable code and human-readable message', () {
      const error = AppError(code: 'unavailable', message: 'Try again later');

      expect(error.code, 'unavailable');
      expect(error.message, 'Try again later');
    });

    test('is a base class capabilities extend with typed fields', () {
      const error = _ValidationError('email');

      expect(error, isA<AppError>());
      expect(error.code, 'validation_failed');
      expect(error.field, 'email');
      expect(error, equals(const _ValidationError('email')));
      expect(error, isNot(equals(const _ValidationError('password'))));
    });

    test('describes itself with its runtime type, code, and message', () {
      const error = _ValidationError('email');

      expect(error.toString(), '_ValidationError(validation_failed): A field is invalid');
    });
  });
}
