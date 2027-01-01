import 'package:modular_core/modular_core.dart';
import 'package:test/test.dart';

String describe(Result<int> result) => switch (result) {
  Ok(:final value) => 'ok:$value',
  Err(:final error) => 'err:${error.code}',
};

void main() {
  group('Result', () {
    const error = AppError(code: 'not_found', message: 'Missing item');

    test('Ok carries its value through an exhaustive switch', () {
      const result = Ok<int>(7);

      expect(describe(result), 'ok:7');
      expect(result.value, 7);
    });

    test('Err carries its typed error through an exhaustive switch', () {
      const result = Err<int>(error);

      expect(describe(result), 'err:not_found');
      expect(result.error, same(error));
    });

    test('Ok and Err have value equality and consistent hash codes', () {
      expect(const Ok<int>(7), equals(const Ok<int>(7)));
      expect(const Ok<int>(7).hashCode, equals(const Ok<int>(7).hashCode));
      expect(const Ok<int>(7), isNot(equals(const Ok<int>(8))));
      expect(const Err<int>(error), equals(const Err<int>(error)));
      expect(const Err<int>(error).hashCode, equals(const Err<int>(error).hashCode));
      expect(const Err<int>(error), isNot(equals(const Ok<int>(0))));
    });

    test('Result is covariant in its value type', () {
      const Result<num> result = Ok<int>(7);
      final num value = switch (result) {
        Ok(:final value) => value,
        Err(:final error) => error.code.length,
      };

      expect(value, 7);
    });

    test('Ok and Err describe themselves for debugging', () {
      expect(const Ok<int>(7).toString(), 'Ok(7)');
      expect(const Err<int>(error).toString(), 'Err(AppError(not_found): Missing item)');
    });
  });
}
