import 'dart:convert';
import 'dart:io';

import 'package:modular_cli/modular_cli.dart';
import 'package:test/test.dart';

void main() {
  final schema = json.decode(
    File('../../schemas/modular.schema.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final properties = schema['properties'] as Map<String, dynamic>;
  final defs = schema[r'$defs'] as Map<String, dynamic>;

  group('modular schema parity', () {
    test('required fields match the validator', () {
      final required = (schema['required'] as List<dynamic>).cast<String>().toSet();

      expect(required, equals(CompositionValidator.requiredFields.toSet()));
    });

    test('known properties match the validator', () {
      expect(properties.keys.toSet(), equals(CompositionValidator.knownFields.toSet()));
    });

    test('schema forbids unknown fields', () {
      expect(schema['additionalProperties'], isFalse);
    });

    test('schemaVersion constant matches the validator', () {
      expect(
        (properties['schemaVersion'] as Map<String, dynamic>)['const'],
        CompositionValidator.supportedSchemaVersion,
      );
    });

    test('runtime enum matches CompositionRuntime wire names', () {
      final runtime = defs['runtime'] as Map<String, dynamic>;

      expect(
        (runtime['enum'] as List<dynamic>).cast<String>(),
        equals([for (final value in CompositionRuntime.values) value.wireName]),
      );
    });

    test('capability definition matches the validator', () {
      final capability = defs['capability'] as Map<String, dynamic>;
      final capabilityProperties = capability['properties'] as Map<String, dynamic>;

      expect(
        (capability['required'] as List<dynamic>).cast<String>().toSet(),
        equals(<String>{'id', 'contract'}),
      );
      expect(capability['additionalProperties'], isFalse);
      expect(
        capabilityProperties.keys.toSet(),
        equals(CompositionValidator.capabilityFields.toSet()),
      );
    });

    test('source definition fields match the validator', () {
      for (final kind in CompositionValidator.sourceKinds) {
        final definition = defs['${kind}Source'] as Map<String, dynamic>;
        final sourceProperties = (definition['properties'] as Map<String, dynamic>).keys.toSet();
        final required = (definition['required'] as List<dynamic>).cast<String>().toSet();

        expect(
          sourceProperties,
          equals(CompositionValidator.sourceFields[kind]!.toSet()),
          reason: 'allowed fields for $kind',
        );
        expect(
          required,
          equals(CompositionValidator.requiredSourceFields[kind]!.toSet()),
          reason: 'required fields for $kind',
        );
        expect(definition['additionalProperties'], isFalse, reason: 'strict $kind union');
        expect(
          (definition['properties'] as Map<String, dynamic>)['source'],
          equals(<String, Object?>{'const': kind}),
        );
      }
    });

    test('part source union covers every validator source kind', () {
      final partSource = defs['partSource'] as Map<String, dynamic>;
      final variants = (partSource['oneOf'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((variant) => (variant[r'$ref'] as String).split('/').last)
          .toSet();

      expect(
        variants,
        equals({for (final kind in CompositionValidator.sourceKinds) '${kind}Source'}),
      );
    });

    test('path and hosted patterns accept documented examples', () {
      final pathPattern = RegExp((defs['pathRef'] as Map<String, dynamic>)['pattern'] as String);
      final gitUrlPattern = RegExp((defs['gitUrl'] as Map<String, dynamic>)['pattern'] as String);
      final hostedVersionPattern = RegExp(
        (defs['hostedVersion'] as Map<String, dynamic>)['pattern'] as String,
      );

      expect(pathPattern.hasMatch('capabilities/auth/contract'), isTrue);
      expect(pathPattern.hasMatch('/abs/path'), isFalse);
      expect(pathPattern.hasMatch('capabilities\\auth'), isFalse);
      expect(pathPattern.hasMatch('../shared/contract'), isFalse);
      expect(pathPattern.hasMatch('capabilities/auth/contract/'), isFalse);
      expect(gitUrlPattern.hasMatch('https://github.com/acme/auth.git'), isTrue);
      expect(gitUrlPattern.hasMatch('git@github.com:acme/auth.git'), isTrue);
      expect(gitUrlPattern.hasMatch('auth/contract'), isFalse);
      expect(hostedVersionPattern.hasMatch('1.0.0'), isTrue);
      expect(hostedVersionPattern.hasMatch('1.0.0-beta.1'), isTrue);
      expect(hostedVersionPattern.hasMatch('^1.0.0'), isFalse);
      expect(hostedVersionPattern.hasMatch('latest'), isFalse);
    });
  });
}
