# modular_core

Minimal primitives shared by `modular` capability contracts, frontends,
backends, and hosts. Pure Dart, zero runtime dependencies, no Flutter, I/O, or
network imports.

Part of the post-1.0 `modular` template line; design and boundaries are in
[`docs/MODULAR-TEMPLATE-PLAN.md`](../../../docs/MODULAR-TEMPLATE-PLAN.md) §2–§4.

## Primitives

| Type | Purpose |
|---|---|
| `Result<T>` | Sealed outcome: `Ok<T>(value)` or `Err<T>(error)`, matched exhaustively. |
| `AppError` | Base class for typed application errors; carries a stable `code` and human-readable `message`. Capabilities extend it with domain fields. |
| `Capability` | Value type for capability identity and version (`id@version`, for example `auth@1`). Validates the id and requires `version >= 1`. |
| `Port` | Value type for a versioned port reference (`Name@version`, for example `AuthPort@1`). `Port.parse` accepts the `Name@version` form and throws `FormatException` when malformed. |

```dart
import 'package:modular_core/modular_core.dart';

Result<int> loadCount() => const Ok(3);

String describe(Result<int> result) => switch (result) {
  Ok(:final value) => 'count: $value',
  Err(:final error) => 'failed: ${error.code}',
};
```

## Non-goals

- No behaviour, registries, service locators, serialization, networking, or
  platform APIs.
- No capability-specific, provider-specific, or transport types; those belong
  to capability contracts or adapters.

## Commands

Run from `modular/core/modular_core`:

```sh
dart pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

`test/src/package_policy_test.dart` fails if `lib/` gains a `dart:` or
`package:` import, keeping the package dependency-free.
