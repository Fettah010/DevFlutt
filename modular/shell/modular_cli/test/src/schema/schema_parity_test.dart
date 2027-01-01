import 'dart:convert';
import 'dart:io';

import 'package:modular_cli/modular_cli.dart';
import 'package:test/test.dart';

void main() {
  final schema = json.decode(
    File('../../schemas/capability.schema.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final properties = schema['properties'] as Map<String, dynamic>;
  final defs = schema[r'$defs'] as Map<String, dynamic>;

  group('capability schema parity', () {
    test('required fields match the validator', () {
      final required = (schema['required'] as List<dynamic>).cast<String>().toSet();

      expect(required, equals(CapabilityDescriptorValidator.requiredFields.toSet()));
    });

    test('known properties match the validator', () {
      expect(properties.keys.toSet(), equals(CapabilityDescriptorValidator.knownFields.toSet()));
    });

    test('schema forbids unknown fields', () {
      expect(schema['additionalProperties'], isFalse);
    });

    test('schemaVersion constant matches the validator', () {
      final schemaVersion = properties['schemaVersion'] as Map<String, dynamic>;

      expect(schemaVersion['const'], CapabilityDescriptorValidator.supportedSchemaVersion);
    });

    test('part enum matches CapabilityPart wire names', () {
      final part = defs['part'] as Map<String, dynamic>;

      expect(
        (part['enum'] as List<dynamic>).cast<String>(),
        equals([for (final value in CapabilityPart.values) value.wireName]),
      );
    });

    test('surface definitions require ports and events', () {
      final surface = defs['surface'] as Map<String, dynamic>;

      expect((surface['required'] as List<dynamic>).cast<String>(), equals(['ports', 'events']));
      expect(surface['additionalProperties'], isFalse);
    });

    test('tests definitions mirror the capability parts', () {
      final tests = defs['tests'] as Map<String, dynamic>;
      final testProperties = tests['properties'] as Map<String, dynamic>;

      expect(
        testProperties.keys.toSet(),
        equals({for (final value in CapabilityPart.values) value.wireName}),
      );
      expect(tests['additionalProperties'], isFalse);
    });

    test('agent definition requires entryFiles and budgetLines', () {
      final agent = defs['agent'] as Map<String, dynamic>;

      expect(
        (agent['required'] as List<dynamic>).cast<String>(),
        equals(['entryFiles', 'budgetLines']),
      );
      expect(agent['additionalProperties'], isFalse);
    });

    test('port and event patterns accept the documented examples', () {
      final portPattern = RegExp((defs['portRef'] as Map<String, dynamic>)['pattern'] as String);
      final eventPattern = RegExp((defs['eventRef'] as Map<String, dynamic>)['pattern'] as String);

      expect(portPattern.hasMatch('AuthPort@1'), isTrue);
      expect(portPattern.hasMatch('HttpClientPort@2'), isTrue);
      expect(portPattern.hasMatch('authPort@1'), isFalse);
      expect(portPattern.hasMatch('AuthPort@01'), isFalse);
      expect(eventPattern.hasMatch('session.signed_in@1'), isTrue);
      expect(eventPattern.hasMatch('sync.completed@1'), isTrue);
      expect(eventPattern.hasMatch('session-signed-in@1'), isFalse);
    });
  });
}
