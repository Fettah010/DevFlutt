# DevFlutt

**A blank-first Flutter template and project generator for Android-first apps.** Begin with a small
Flutter app, or compose a standalone project from the modules your product needs.

| | |
|---|---|
| Latest published version | [`v0.11.0-rc.1` pre-release](https://github.com/Fettah010/DevFlutt/releases/tag/v0.11.0-rc.1) |
| Flutter / Dart | Flutter `3.47.7` (CI) / Dart `3.13.x` |
| Android | JDK `17`, compile/target SDK `36`, minimum SDK `24` |
| License | [MIT](LICENSE) |

> `v1.0.0` has not been released. `v0.11.0` is the release candidate and freeze of the
> `v0.10.0` feature set; its public contracts are frozen.
> Follow progress in the [roadmap](Flutter-Android-App-Template-Roadmap-v0.1.0-to-v1.0.0.md)
> and [release plans and reports](docs/releases/).

## What it provides

- **A genuinely minimal start:** the `blank` preset has no app-owned network calls, optional
  services, or app-owned Android runtime permissions.
- **Composable projects:** a bundled Dart CLI validates module dependencies, conflicts, and
  platform support before it writes a project.
- **Independent generated apps:** each output contains its selected code and a `.devflutt.yaml`
  origin marker; it does not depend on this repository at runtime.
- **Honest integration examples:** provider, offline, commerce, background, notification, and
  update samples document their platform and service limits.

## Get started

### Run the template app

```bash
git clone https://github.com/Fettah010/DevFlutt.git
cd DevFlutt
flutter pub get
flutter test
flutter run --flavor dev
```

A connected Android device or emulator is required to run the app. Android build commands must
select a flavor: `dev`, `staging`, or `prod`.

### Generate a project

From the repository root, resolve the bundled generator's own dependencies (it is a separate
Dart package) and create a minimal app:

```bash
(cd tool/ftemplate_cli && dart pub get)
dart run tool/ftemplate_cli/bin/ftemplate.dart create \
  --name "My App" --org com.example --preset blank --output ./my_app
```

Choose a larger preset or preview a selection without writing files:

```bash
dart run tool/ftemplate_cli/bin/ftemplate.dart create \
  --name "My App" --org com.example --preset full --output ./my_app

dart run tool/ftemplate_cli/bin/ftemplate.dart create \
  --name "My App" --org com.example --preset recommended \
  --backend supabase --dry-run
```

Use `--help` to see every CLI option. Authentication (`--auth`) and data backends (`--backend`)
are selected independently. See the [module catalog](docs/MODULES.md) and
[compatibility guide](docs/COMPATIBILITY.md) before choosing providers or platform-specific
modules.

## Presets

| Preset | Includes |
|---|---|
| `blank` | Minimal runnable Flutter application |
| `core` | Architecture, state management, routing, design system, and example feature |
| `demo` | Core plus component showcase |
| `recommended` | Core plus networking, secure storage, and diagnostics |
| `commerce` | Recommended plus catalog, cart, and checkout examples; optional local cart persistence |
| `full` | All compatible non-provider Android modules; choose auth and backend separately |

Presets are starting points. Add modules individually and let the generator validate the selected
composition before creating output.

## Verify changes

Run the repository verification wrapper from the root. It prints each check, stops on failure,
and writes logs under `build/verify-logs/`.

```powershell
.\tool\verify\verify.ps1
```

```bash
./tool/verify/verify.sh
```

CI also generates projects across the supported presets and provider combinations. See the
[testing guide](docs/TESTING.md) for local commands and the current matrix.

## Repository layout

```text
lib/                    Reference Flutter app
test/                   Reference app unit and widget tests
integration_test/       Generated app integration coverage
bricks/project/         Generated project templates
manifests/              Module, preset, and schema manifests
tool/ftemplate_cli/     Dart project generator
tool/verify/            Local release verification wrappers
.github/workflows/      CI and Android UI verification
docs/                   Architecture, modules, compatibility, security, and release records
```

## Platform and security boundaries

- A module adds only its selected dependencies, configuration, registrations, and permissions.
  Release manifests are checked by the verification pipeline.
- Firebase and Supabase examples need project configuration. Live provider flows are not claimed
  as tested without owner-provided services and credentials.
- Checkout examples send product identifiers and quantities to a server contract. Client totals
  are display estimates; no payment credentials are collected or stored.
- WorkManager schedules follow Android constraints and are not exact timers. Play in-app updates
  require an eligible Google Play installation.
- The GitHub template creates a snapshot. Future upstream changes do not automatically update a
  generated app.

Review the [security baseline](docs/SECURITY-BASELINE.md),
[upgrade guide](docs/UPGRADING.md), and [security policy](SECURITY.md) before production use.

## Documentation

| Guide | Description |
|---|---|
| [Architecture](docs/ARCHITECTURE.md) | Generated app structure and key design choices |
| [Module authoring](docs/MODULE_AUTHORING.md) | Manifest, template, and test workflow for contributors |
| [Modules](docs/MODULES.md) | Module catalog, provider choices, and CLI options |
| [Compatibility](docs/COMPATIBILITY.md) | Tested toolchain, generated matrix, and platform limits |
| [Testing](docs/TESTING.md) | Local checks, generated-project verification, and CI |
| [Security baseline](docs/SECURITY-BASELINE.md) | Security controls and responsibility boundaries |
| [Upgrading generated apps](docs/UPGRADING.md) | Compare and manually adopt upstream template changes |
| [Releasing](docs/RELEASING.md) | Release gates, versioning, tags, and rollback policy |
| [Troubleshooting](docs/TROUBLESHOOTING.md) | Common generation, build, and platform issues |
| [Roadmap](Flutter-Android-App-Template-Roadmap-v0.1.0-to-v1.0.0.md) | Release sequence and milestone scope |
| [Release plans and reports](docs/releases/) | Per-version plans and evidence |
| [Contributing](CONTRIBUTING.md) | Contribution workflow |
| [Execution protocol](FLUTTER-AGENT-EXECUTION-PROTOCOL.md) | Repository maintenance and release gates |

## License

DevFlutt is distributed under the [MIT License](LICENSE).
