import 'package:modular_core/modular_core.dart';
import 'package:test/test.dart';

void main() {
  group('Port', () {
    test('formats as Name@version', () {
      final port = Port(name: 'AuthPort', version: 1);

      expect(port.name, 'AuthPort');
      expect(port.version, 1);
      expect(port.toString(), 'AuthPort@1');
    });

    test('parses the Name@version form', () {
      final port = Port.parse('HttpClientPort@2');

      expect(port, equals(Port(name: 'HttpClientPort', version: 2)));
      expect(port.toString(), 'HttpClientPort@2');
    });

    test('has value equality and consistent hash codes', () {
      final first = Port(name: 'AuthPort', version: 1);
      final second = Port.parse('AuthPort@1');

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
      expect(first, isNot(equals(Port(name: 'AuthPort', version: 2))));
      expect(first, isNot(equals(Port(name: 'CartPort', version: 1))));
    });

    test('rejects invalid names', () {
      for (final name in ['', 'authPort', 'Auth_Port', '1Port', 'Auth Port']) {
        expect(() => Port(name: name, version: 1), throwsArgumentError, reason: name);
      }
    });

    test('rejects versions below 1', () {
      expect(() => Port(name: 'AuthPort', version: 0), throwsRangeError);
      expect(() => Port(name: 'AuthPort', version: -3), throwsRangeError);
    });

    test('rejects malformed references', () {
      for (final reference in [
        '',
        'AuthPort',
        '@1',
        'AuthPort@',
        'AuthPort@0',
        'AuthPort@01',
        'AuthPort@1@2',
        'authPort@1',
        'AuthPort@one',
        'AuthPort@-1',
        'AuthPort @1',
      ]) {
        expect(() => Port.parse(reference), throwsFormatException, reason: reference);
      }
    });
  });
}
