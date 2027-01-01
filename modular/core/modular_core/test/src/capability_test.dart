import 'package:modular_core/modular_core.dart';
import 'package:test/test.dart';

void main() {
  group('Capability', () {
    test('stores a validated id and version', () {
      final capability = Capability(id: 'auth', version: 1);

      expect(capability.id, 'auth');
      expect(capability.version, 1);
      expect(capability.toString(), 'auth@1');
    });

    test('accepts lowercase letters, digits, and hyphens after a leading letter', () {
      expect(Capability(id: 'a', version: 1).id, 'a');
      expect(Capability(id: 'secure-storage2', version: 10).toString(), 'secure-storage2@10');
    });

    test('has value equality and consistent hash codes', () {
      final first = Capability(id: 'auth', version: 1);
      final second = Capability(id: 'auth', version: 1);

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
      expect(first, isNot(equals(Capability(id: 'auth', version: 2))));
      expect(first, isNot(equals(Capability(id: 'cart', version: 1))));
    });

    test('rejects invalid ids', () {
      for (final id in ['', 'Auth', '1auth', 'auth_user', 'auth ', '-auth']) {
        expect(() => Capability(id: id, version: 1), throwsArgumentError, reason: id);
      }
    });

    test('rejects versions below 1', () {
      expect(() => Capability(id: 'auth', version: 0), throwsRangeError);
      expect(() => Capability(id: 'auth', version: -1), throwsRangeError);
    });
  });
}
