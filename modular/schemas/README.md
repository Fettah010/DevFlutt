# Modular descriptor schemas

Normative JSON Schema (draft 2020-12) contracts and the Dart validators that
enforce them for the post-1.0 `modular` template line. Design context lives in
[`docs/MODULAR-TEMPLATE-PLAN.md`](../../docs/MODULAR-TEMPLATE-PLAN.md); P0 scope
is in [`docs/releases/modular-v0.1.0-plan.md`](../../docs/releases/modular-v0.1.0-plan.md).

| Schema | Validator | Status |
|---|---|---|
| `capability.schema.json` (`capability.yaml`) | `CapabilityDescriptorValidator` in `modular/shell/modular_cli` | P0 |
| `modular.schema.json` (`modular.yaml`) | composition validator in `modular/shell/modular_cli` | T03 |

## `capability.yaml`

One file per capability describes its identity, parts, provided/consumed ports
and events, configuration keys, permissions, test commands, and agent entry
budget.

Required fields: `schemaVersion`, `id`, `version`, `parts`, `provides`,
`consumes`, `configKeys`, `permissions`, `tests`, `agent`. Unknown fields are
rejected at every level.

| Field | Rule |
|---|---|
| `schemaVersion` | Must be `1`; identifies the descriptor format, separate from the capability `version`. |
| `id` | Lowercase letters, digits, and hyphens; starts with a letter (`auth`, `secure-storage2`). |
| `version` | Integer `>= 1`; the capability contract version. |
| `parts` | Non-empty unique list of `contract`, `frontend`, `backend`. |
| `provides`, `consumes` | Mapping with required `ports` and `events` lists. Ports are `Name@version` (`[A-Z][A-Za-z0-9]*@[1-9][0-9]*`, for example `AuthPort@1`); events are lowercase dotted topics with a version (`session.signed_in@1`). |
| `configKeys` | Unique uppercase keys (`AUTH_BASE_URL`). |
| `permissions` | Unique non-empty permission names without whitespace. |
| `tests` | Mapping of declared part name to a non-empty test command. Every declared part needs a command, and commands for undeclared parts are rejected. |
| `agent` | `entryFiles` (non-empty unique repository-relative POSIX paths; no leading slash, backslash, drive, `.` or `..` segment, or trailing slash) and `budgetLines` (integer `>= 1`, a proposed target calibrated in phase P3). |

## Validator contract

- Entry points: `CapabilityDescriptorValidator.parseYaml(source, sourceName: ...)`
  and `.validate(decodedDocument, sourceName: ...)`.
- Input is parsed with `package:yaml`; YAML syntax errors and duplicate mapping
  keys are rejected before field validation.
- Valid input returns `Ok<CapabilityDescriptor>` with immutable collections.
  Invalid input returns `Err<CapabilityDescriptor>` carrying a `SchemaError`
  (`code: 'schema_invalid'`) whose `issues` list every finding with a path
  (`parts[1]`, `agent.entryFiles[0]`, `$`) and a message that states what is
  wrong and how to fix it.
- Validators are pure: no file-system access beyond the provided string, no
  network calls, no writes, no code execution.
- The JSON Schema documents the shape; the Dart validator additionally enforces
  cross-field rules (tests for exactly the declared parts, path safety). A parity
  test in `modular/shell/modular_cli/test/src/schema/schema_parity_test.dart`
  keeps required fields, known fields, constants, and part names aligned. Update
  both files together and update the sketch in `docs/MODULAR-TEMPLATE-PLAN.md`
  when a field changes.

## Scope boundary (P0)

P0 validates each descriptor and composition file structurally plus
descriptor-level invariants. Cross-capability graph resolution (matching
`provides`/`consumes`, port version negotiation across capabilities), `git` or
`hosted` source resolution, `module.lock`, and generated registries belong to
P1 (`modular link`/`graph`). P0 performs no writes.

## Commands

From `modular/shell/modular_cli`:

```sh
dart pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```
