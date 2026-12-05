# DevFlutt

**A blank-first Flutter app template and project generator for Android-first apps.** Start from a small runnable app, or generate a project with only the presets and modules you need.

| | |
|---|---|
| Latest release | [`v0.9.1` — pre-release](https://github.com/Fettah010/DevFlutt/releases/tag/v0.9.1) |
| Tested Flutter / Dart | Flutter `3.47.7` / Dart `3.13.x` |
| Android | JDK 17, compile/target SDK 36, min SDK 24 |
| License | [MIT](LICENSE) |

> The `v1.0.0` release is not available yet. The next planned milestone is integration hardening (`v0.10.0`). See the [roadmap](Flutter-Android-App-Template-Roadmap-v0.1.0-to-v1.0.0.md) and [release reports](docs/releases/).

## Why DevFlutt

- **Blank stays blank.** The blank preset has no app-owned network calls, optional services, or runtime permissions.
- **Generate only what you choose.** A bundled Dart CLI composes versioned modules, checks dependencies and conflicts, and reports selected platform changes.
- **Generated apps stand on their own.** Projects include their selected code and a `.devflutt.yaml` origin marker; they do not depend on this repository at runtime.
- **Bounded examples.** Provider, offline, commerce, background-work, notification, and update integrations describe their limits instead of promising behavior that the platform or backend does not guarantee.

## Quickstart

### Run the template app

```bash
git clone https://github.com/Fettah010/DevFlutt.git
cd DevFlutt
flutter pub get
flutter test
flutter run --flavor dev
```

Android builds use the `dev`, `staging`, or `prod` flavor. A connected device or emulator is required to run the app.

### Generate an app

From the repository root, resolve the CLI dependencies and generate a project:

```bash
dart pub get
dart run tool/ftemplate_cli/bin/ftemplate.dart create \
  --name "My App" --org com.example --preset blank --output ./my_app
```

Generate a ready-made app with the full Android module set, or preview a selection without writing files:

```bash
dart run tool/ftemplate_cli/bin/ftemplate.dart create \
  --name "My App" --org com.example --preset full --output ./my_app

dart run tool/ftemplate_cli/bin/ftemplate.dart create \
  --name "My App" --org com.example --preset recommended --backend supabase --dry-run
```

The CLI supports `--help` for all options. Authentication (`--auth`) and data backend (`--backend`) are selected independently. Provider support and platform constraints are documented in [Modules](docs/MODULES.md) and [Compatibility](docs/COMPATIBILITY.md).

## Presets

| Preset | Includes |
|---|---|
| `blank` | Minimal runnable Flutter application |
| `core` | Recommended architecture, state management, routing, design system, and example feature |
| `demo` | Core plus component showcase |
| `recommended` | Core plus networking, secure storage, and diagnostics |
| `commerce` | Recommended plus catalog/cart/checkout examples and optional local cart persistence |
| `full` | All compatible non-provider modules for Android; provider selection remains explicit |

Presets are starting points. Add individual modules or choose an auth provider and backend separately; the generator validates incompatible selections before writing output. See the [module catalog](docs/MODULES.md) for details.

## Requirements

| Tool | Tested version |
|---|---|
| Flutter | `3.47.7` stable |
| Dart | `3.13.x` (bundled with Flutter) |
| JDK | `17` |
| Android SDK | compile/target `36`, min `24` |

Install Flutter using the [official installation guide](https://docs.flutter.dev/install). See [Compatibility](docs/COMPATIBILITY.md) for Android behavior, package constraints, and platform limitations.

## Verify changes

Run the repository verification wrapper from the root. It prints each check, propagates failures, and writes logs under `build/verify-logs/`.

```powershell
.\tool\verify\verify.ps1
```

```bash
./tool/verify/verify.sh
```

The release workflow also checks generated projects across supported presets and module combinations. The [testing guide](docs/TESTING.md) describes local checks and the CI matrix.

## Project layout

```text
lib/                    Reference Flutter app
test/                   App unit and widget tests
integration_test/       Generated app integration coverage
bricks/project/         Generated project templates
manifests/              Module, preset, and schema manifests
tool/ftemplate_cli/     Dart project generator
tool/verify/            Local release verification wrappers
.github/workflows/      CI and Android UI verification
docs/                   Architecture, module, compatibility, and release docs
```

## Security and platform boundaries

- The blank preset makes no app-owned network requests and declares no app-owned Android runtime permissions.
- A module adds only its selected dependencies, configuration, registrations, and permissions. Generated release manifests are checked by the verification pipeline.
- Firebase and Supabase examples require project configuration; live provider flows are not claimed as tested without owner-provided services and credentials.
- Checkout examples send product identifiers and quantities to a server contract. Client totals are display estimates, not authoritative prices; no payment credentials are collected or stored.
- WorkManager schedules are subject to Android constraints and are not exact timers. Play in-app updates require an eligible Google Play installation.
- GitHub template use copies a snapshot. Future upstream changes do not automatically update an app generated from that copy.

Read the [security baseline](docs/SECURITY-BASELINE.md), [upgrade guide](docs/UPGRADING.md), and [security policy](SECURITY.md) before adopting modules in a production app.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Module catalog and CLI options](docs/MODULES.md)
- [Compatibility and tested toolchain](docs/COMPATIBILITY.md)
- [Testing and CI](docs/TESTING.md)
- [Security baseline](docs/SECURITY-BASELINE.md)
- [Upgrading generated apps](docs/UPGRADING.md)
- [Release roadmap](Flutter-Android-App-Template-Roadmap-v0.1.0-to-v1.0.0.md)
- [Release plans and reports](docs/releases/)
- [Contributing](CONTRIBUTING.md)
- [Execution protocol](FLUTTER-AGENT-EXECUTION-PROTOCOL.md)

## License

DevFlutt is distributed under the [MIT License](LICENSE).
