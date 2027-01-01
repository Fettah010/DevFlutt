import '../descriptors/capability_part.dart';
import 'composition_runtime.dart';
import 'part_source.dart';

/// One capability entry in `modular.yaml`.
final class CapabilityComposition {
  CapabilityComposition({required this.id, required Map<CapabilityPart, PartSource> parts})
    : parts = Map<CapabilityPart, PartSource>.unmodifiable(parts);

  /// Capability identifier, matching its `capability.yaml` id.
  final String id;

  /// Source for each composed part.
  final Map<CapabilityPart, PartSource> parts;

  /// Source for [part], or `null` when the part is not composed.
  PartSource? sourceFor(CapabilityPart part) => parts[part];
}

/// A validated `modular.yaml` composition descriptor.
final class ModularComposition {
  ModularComposition({
    required this.schemaVersion,
    required this.composition,
    required List<CapabilityComposition> capabilities,
    required this.runtime,
  }) : capabilities = List<CapabilityComposition>.unmodifiable(capabilities);

  /// Descriptor format version, currently 1.
  final int schemaVersion;

  /// Composition identifier.
  final String composition;

  /// Active capabilities and their part sources.
  final List<CapabilityComposition> capabilities;

  /// Selected backend runtime transport.
  final CompositionRuntime runtime;
}
