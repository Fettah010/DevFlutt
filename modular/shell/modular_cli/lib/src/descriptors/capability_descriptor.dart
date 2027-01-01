import 'package:modular_core/modular_core.dart';

import 'capability_part.dart';

/// Ports and events a capability provides or consumes.
final class CapabilitySurface {
  CapabilitySurface({required List<Port> ports, required List<String> events})
    : ports = List<Port>.unmodifiable(ports),
      events = List<String>.unmodifiable(events);

  /// Versioned port contracts.
  final List<Port> ports;

  /// Versioned event topics, for example `session.signed_in@1`.
  final List<String> events;
}

/// Agent navigation budget declared by a capability descriptor.
final class AgentDescriptor {
  AgentDescriptor({required List<String> entryFiles, required this.budgetLines})
    : entryFiles = List<String>.unmodifiable(entryFiles);

  /// Repository-relative entry paths an agent should read first.
  final List<String> entryFiles;

  /// Proposed line budget for the capability's agent context.
  final int budgetLines;
}

/// A validated `capability.yaml` descriptor.
final class CapabilityDescriptor {
  CapabilityDescriptor({
    required this.schemaVersion,
    required this.capability,
    required Set<CapabilityPart> parts,
    required this.provides,
    required this.consumes,
    required List<String> configKeys,
    required List<String> permissions,
    required Map<CapabilityPart, String> tests,
    required this.agent,
  }) : parts = Set<CapabilityPart>.unmodifiable(parts),
       configKeys = List<String>.unmodifiable(configKeys),
       permissions = List<String>.unmodifiable(permissions),
       tests = Map<CapabilityPart, String>.unmodifiable(tests);

  /// Descriptor format version, currently 1.
  final int schemaVersion;

  /// Capability identity and version.
  final Capability capability;

  /// Parts this capability ships.
  final Set<CapabilityPart> parts;

  /// Ports and events this capability provides.
  final CapabilitySurface provides;

  /// Ports and events this capability consumes.
  final CapabilitySurface consumes;

  /// Configuration keys the capability reads.
  final List<String> configKeys;

  /// Platform permissions the capability requires.
  final List<String> permissions;

  /// Test command for each declared part.
  final Map<CapabilityPart, String> tests;

  /// Agent entry files and line budget.
  final AgentDescriptor agent;

  /// Capability identifier, for example `auth`.
  String get id => capability.id;

  /// Capability version.
  int get version => capability.version;
}
