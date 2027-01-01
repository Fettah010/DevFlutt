/// Descriptor schemas and validators for the `modular` template line.
///
/// P0 exposes capability and composition descriptor parsing and validation.
/// CLI commands and graph resolution arrive in P1.
library;

export 'src/composition/composition_runtime.dart';
export 'src/composition/composition_validator.dart';
export 'src/composition/modular_composition.dart';
export 'src/composition/part_source.dart';
export 'src/descriptors/capability_descriptor.dart';
export 'src/descriptors/capability_descriptor_validator.dart';
export 'src/descriptors/capability_part.dart';
export 'src/schema/validation.dart';
export 'src/schema/yaml_document.dart';
