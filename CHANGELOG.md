# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Post-1.0 `modular` template line, phase P0: pure-Dart `modular_core` primitives (`Result`,
  `AppError`, `Capability`, `Port`); `capability.yaml` and `modular.yaml` JSON Schemas with
  Dart validators and actionable diagnostics; L0 gate in local verify scripts and CI with
  lockfile-enforced resolution, formatting, `dart analyze --fatal-infos`, a JSON test-result
  guard rejecting zero tests/skips/failures, OSV scanning and licence inventory coverage for
  the new lockfiles, and a `modular_core` dependency/import policy check.
- Design proposal `docs/MODULAR-TEMPLATE-PLAN.md`, P0 plan
  `docs/releases/modular-v0.1.0-plan.md`, and living report
  `docs/releases/modular-v0.1.0-report.md`.

### Changed

- `THIRD-PARTY-NOTICES.md` regenerated from the two added modular lockfiles.
- `docs/TESTING.md` documents the modular L0 commands and updated five-lockfile dependency audit.

### Notes

- No `v1.0.0` tags, releases, generator CLI surface, module manifests, presets, or generated
  output changed. The modular line creates no tag or release in P0.

## [1.0.0] - 2026-12-30

### Changed

- Stable `v1.0.0` release of the blank-first Flutter Android app template and bundled
  `ftemplate` generator. Public CLI flags, module IDs, manifest schema, presets, generated
  layout, config keys, and pinned SDK constraints remain frozen from `v0.11.0`.
- **Owner-approved scope decision (2026-12-30):** `v1.0.0` generates Android-only projects.
  There is no `ios/` scaffold and no iOS build claim; iOS generation is deferred to a
  post-1.0.0 feature. Android-only module selections for `--platforms ios` continue to be
  rejected with actionable diagnostics before writing.

### Fixed

- Auth adapters: contain token failures from Firebase `userChanges`, map non-SDK provider
  exceptions to typed `AuthError`, guard post-await user dereference during refresh,
  publish in-memory sign-out before secure-store clearance, validate all stored REST
  session fields strictly, avoid double-decoding redirect destinations, and clear local
  sign-out state even on non-`AuthError` backend logout failures.
- Generator: `--dry-run` lists the exact planned files and reports overwrite status;
  `--force` renames an existing destination to a sibling backup before moving generated
  output and restores it on failure; malformed YAML/filesystem errors produce actionable
  non-zero exits; module manifests now match generated files and native changes.
- Retains the `v0.11.0-rc.2` fixes: strict `--org`/`--name` validation and YAML quoting,
  and cold-start `authAdapter.restoreSession()` in generated bootstrap.

### Verification and limits

- Exact-head CI (40 jobs including the 33-case generated-project matrix), API 35 Patrol,
  local `verify.ps1`, red-first auth/generator regression tests, and clean-clone quickstart.
- Not verified / owner actions: Google Play internal-track updates, physical-device
  lifecycle and repeated performance samples, iOS generation/build, external human review,
  production app signing, and Firebase Console issue/health diagnostics. See
  `docs/releases/v1.0.0-report.md`.

## [0.11.0-rc.2] - 2026-12-29

### Fixed

- Reject invalid `--org` values and control/quote characters in `--name` before generation,
  and quote YAML-significant application names in `pubspec.yaml` and `.devflutt.yaml`.
  Previously an attacker-influenced `--org` could inject Gradle/Kotlin code and a name
  containing `:` or `#` could corrupt generated YAML. Invalid input now exits 64 with an
  actionable message and writes no files.
- Generated `bootstrap()` now calls `authAdapter.restoreSession()` before the first frame when
  an authentication adapter is selected, with a fail-closed sign-out attempt on restoration
  failure. Previously cold-start sessions stayed in `AuthStatus.unknown`.

### Verification

- Exact-head CI on commit `3036a5f6b48600ccbe5aa93beb28bf1d347d1865` passed all 40 jobs
  ([run 52570232494](https://github.com/Fettah010/DevFlutt/actions/runs/52570232494)) and
  API 35 Patrol passed ([run 52570232616](https://github.com/Fettah010/DevFlutt/actions/runs/52570232616)).
  Local API 36 emulator Patrol, generated platform-services integration tests (notification
  permission denied and granted), and the 5-run proxy performance probe are recorded in
  `docs/releases/v0.11.0-report.md`.
- The `v0.11.0-rc.1` tag and release remain unchanged; this iteration is published as
  `v0.11.0-rc.2`.

## [0.11.0-rc.1] - 2026-12-29

### Changed

- Release candidate and freeze: version identifiers are aligned across `pubspec.yaml`,
  the generator CLI, generated `.devflutt.yaml` metadata, and release notes. No public
  CLI flags, module IDs, manifest schema, presets, generated layout, dependencies, or
  SDK constraints changed from `v0.10.0`.

### Verification limits

- Unchanged from `v0.10.0`: Google Play internal-track updates, physical-device behavior
  and repeated performance samples, iOS builds, independent external review, production
  app signing, and Firebase Console issue/health diagnostics are not verified.
- Exact-head CI on commit `ecced1613fcf9a54aa2270a3260e1263dfb1011f` passed all 40 jobs,
  including the 33-case generated-project matrix ([run 52436917250](https://github.com/Fettah010/DevFlutt/actions/runs/52436917250));
  exact-head API 35 Patrol passed ([run 52436917189](https://github.com/Fettah010/DevFlutt/actions/runs/52436917189)).
  A clean clone passed the README quickstart, generated a release APK, and passed `verify.ps1` 17/17.
  The RC gates and publication evidence are recorded in `docs/releases/v0.11.0-report.md`.

## [0.10.0] - 2026-12-07

### Added

- Exhaustive module-pair compatibility classification and expanded generated-project CI coverage
  for all auth/backend combinations, all named presets, and the maximum Android composition.
- Generated auth, persistence/offline, commerce, notification, and update-fallback checks, plus
  architecture, module-authoring, troubleshooting, and upgrade guidance.
- Live Supabase and dedicated Firebase test-project validation evidence, including email
  verification, retained-session refresh, owner-scoped database access, and test-data cleanup.

### Changed

- Release verification now records generated APK size samples, exact CI/Patrol results, and
  explicit device/provider limits.

### Verification limits

- Google Play internal-track update behavior, physical-device behavior and repeated performance
  samples, iOS builds, independent external review, production app signing, and Firebase Console
  issue/health diagnostics were not verified. The release claims are limited to the emulator,
  generated-project, and bounded live-provider evidence recorded in `docs/releases/v0.10.0-report.md`.
- This GitHub pre-release contains the source template and release evidence; it does not distribute
  a Play-uploaded or production-signed mobile app.

## [0.9.1] - 2026-11-01

### Added

- Independent data-backend selection with `--backend none|rest|firebase|supabase`, shared
  Firebase/Supabase initialization cores, and provider-specific Firestore and
  Postgres/PostgREST modules. Added the `commerce` and Android-only `full` presets without
  implicitly selecting an auth or data provider.
- A required 25-case generated-project CI matrix covering all named presets, each data
  backend, matching auth/data pairs, and the maximum-capability Android composition; matrix
  enumeration verifies each case's exact selection and permission expectations, and
  generated test runs fail on missing cases, zero tests, or skipped tests.
- Module setup guides for the Firebase and Supabase shared cores and generated-project
  validation reports as CI artifacts.
- A non-installing Android device performance probe that verifies the installed APK matches
  the measured single-APK artifact and records process-cold startup, memory, and available
  frame diagnostics with raw output.

### Fixed

- Generated-project CI now retries transient Android NDK installation failures and verifies
  the requested NDK revision through the configured Android SDK root.

## [0.9.0] - 2026-11-01

### Added

- Opt-in Flutter localization module with English/Arabic resources, locale-aware number,
  currency, and date helpers; the blank preset remains localization-free.
- Expanded the optional design system with validated fields, offline and empty/error/loading
  states, list rows, confirmation dialogs, bottom sheets, and high-contrast theme variants.
- Added shared route motion tokens and reduced-motion-aware page transitions, plus generated
  widget checks for tap-target size, labels, contrast, keyboard traversal, RTL and text scaling.
- Added a manual Android accessibility review checklist. Device-level assistive-technology
  review remains required before release.

## [0.8.0] - 2026-11-01

### Added

- Opt-in Android WorkManager, local notification, and Google Play in-app update modules,
  with app-owned interfaces and fake-backed tests. Existing presets remain unchanged.
- Conditional notification permission and core-library desugaring for the local-notifications
  module, plus generated-project release-manifest checks for `POST_NOTIFICATIONS`.
- Documentation for platform setup, permission timing, notification route validation,
  background scheduling limits, and Play internal-track testing.

### Security and behavior boundaries

- WorkManager inputs must not contain secrets; local notification payloads are validated
  internal routes and do not confer authorization. Play update flows require Google Play
  installation, with an HTTPS listing fallback.

## [0.7.0] - 2026-10-27

### Added

- v0.7 persistence and feature modules: non-sensitive preferences, Drift/SQLite with a v1→v2
  migration, an explicit-refresh offline notes sample, a demo cart/checkout contract, and an
  optional Drift-backed cart store. Existing presets remain unchanged.
- Generator support for optional module development dependencies and generated-project
  coverage for each v0.7 module composition.

### Security and behavior boundaries

- Offline refresh invalidates freshness before a request; failed refreshes preserve local
  records and leave queued writes for explicit replay with stable operation IDs.
- The database is unencrypted, preferences are not for secrets, and the commerce estimate is
  not authoritative checkout pricing. No payment SDK or background sync is included.

## [0.6.0] - 2026-10-26

### Added

- A Patrol smoke test that launches the actual reference app and verifies its visible home
  content and semantics, plus native lifecycle, system-theme, and Wi-Fi-disabled regression
  tests.
- A local Patrol runner that selects an explicit device or AVD, waits for Android boot,
  records tool/device details, enforces timeouts and nonempty successful test summaries, and
  captures Patrol/Flutter/Android logcat on failures.
- Android instrumentation host setup and build-time test discovery, so Patrol tests are
  reported as native JUnit tests instead of silently producing an empty Gradle report.
- An emulator-backed Patrol CI workflow with uploaded reports, videos, screenshots, and
  runner diagnostics.
- Unit tests for Patrol result-summary validation.

### Changed

- Pin Patrol 4.10.0 and Patrol CLI 4.8.0; refresh third-party license notices.
- Replace the synthetic generated-project Patrol matrix with real reference-app coverage.

### Removed

- Placeholder permission checks that passed without requesting a permission or observing a
  system permission flow.

### Notes

- The Wi-Fi test verifies that the blank app renders while Wi-Fi is disabled; it does not
  claim offline data synchronization. Physical-device, iOS, and generated-project Patrol
  coverage remain unverified or deferred.

## [0.5.0] - 2026-10-22

### Added

- ADR-006 (auth and backend adapters, capability descriptors, and token-refresh
  serialization), with dated evidence and revisit triggers.
- New modules: `auth-core`, `auth-rest`, `auth-firebase`, and `auth-supabase`. The three
  adapters are mutually exclusive.
- A provider-neutral authentication contract: `AuthAdapter`, `AuthSession`, `AuthUser`,
  `AuthState`, a sealed `AuthError`, and an `AuthCapability` descriptor. No provider SDK
  type appears in a signature.
- A shared contract-test suite, run against every adapter over the capabilities that
  adapter implements.
- A single-flight `TokenRefreshCoordinator`: concurrent expired-token requests cause
  exactly one refresh, and a refresh that fails signs the user out instead of being
  retried.
- A router redirect that sends an unauthenticated user to the login location and preserves
  the intended destination of a protected deep link, without looping.
- New generator options: `--auth none|rest|firebase|supabase` selects a provider, and
  `--auth-capability` declares a capability the application needs. A selection whose
  provider cannot satisfy a declared capability is refused before anything is written.
- An optional `capabilities` field in the module manifest schema.
- A `FakeAuthAdapter`, so an application can test its own features without a provider.
- Documentation: `docs/modules/auth-core.md`, `docs/modules/auth-rest.md`,
  `docs/modules/auth-firebase.md`, `docs/modules/auth-supabase.md`, and `docs/DEFERRED.md`.

### Changed

- The Supabase adapter persists the session through the template's secure store rather
  than the package's `shared_preferences` default, so the refresh token is not written to
  an unencrypted, auto-backed-up file.
- The `verify` script resolves `aapt2.exe` on Windows. The release-permission check
  previously always skipped locally, so it never ran outside CI.

### Fixed

- The Firebase configuration placeholder is no longer shaped like an API key, so a secret
  scanner cannot mistake it for a credential.
- **A project with a network client now declares the `INTERNET` permission.** The generator
  collected the permissions declared by the module manifests but never wrote them into the
  Android manifest, so a release build of a `recommended`, `auth-rest`, or `auth-supabase`
  project could not reach the network at all: Flutter's debug manifest adds the permission
  and the release manifest does not. The permission is now declared by the `networking`,
  `auth-firebase`, and `auth-supabase` modules and written into the main manifest through
  a bounded insertion point. A project without a network client still declares none.

### Notes

- No preset changes. The provider is chosen explicitly, never guessed.
- The live Firebase and Supabase flows are not verified: no provider project was available.
  Every provider behaviour in this release is contract-tested against a fake.

## [0.4.0] - 2026-10-22

### Added

- ADR-004 (HTTP client, typed error model, retry policy, cache policy, and token-refresh
  serialization) and ADR-007 (logging, crash-reporting, and analytics adapters with their privacy
  defaults), both with dated evidence and revisit triggers.
- New modules: `logging`, `networking`, `secure-storage`, and `diagnostics`.
- New `recommended` preset: the core project plus the HTTP, diagnostic, and secure-storage
  plumbing.
- A structured logger with severity, category context, a debug/release verbosity policy, and a
  redactor that runs before any sink, so a sink cannot leak a sensitive value by omission.
- A typed HTTP layer behind an app-owned `ApiClient`: timeouts, cancellation, request
  correlation, typed error mapping, and a bounded retry that never replays a non-idempotent
  request. Only one file imports `dio`.\
- A `FakeApiClient`, so every transport rule is tested with no live service.
- Secure key-value storage behind a `SecureStore` interface, backed by
  `flutter_secure_storage`, with the Android backup exclusion generated so encrypted values are
  never restored without their Keystore key.
- An app-owned `ErrorReporter` interface with a local, in-memory adapter. No provider SDK, no
  analytics, and no telemetry.
- A generated composition root, `lib/app/app_services.dart`, that wires the selected services
  once at startup.
- Three supply-chain gates in CI: a pinned `gitleaks` secret scan, a pinned `osv-scanner`
  dependency audit, and a licence-inventory check.
- `THIRD-PARTY-NOTICES.md`, generated from the lockfiles with each licence read from the
  resolved package's `LICENSE` file.
- `docs/SECURITY-BASELINE.md`, the threat-model boundary, and a mapping of the relevant OWASP
  MASVS areas to the checks that verify them.

### Changed

- The `core` preset now includes `logging`, so a core project has a baseline logging interface
  with no extra dependency.
- The generated root widget gains a nullable `services` field when a service module is selected.
  The constructor stays `const` when no service module is installed.
- The local verify script now runs the generator checks and the licence-inventory check, and its
  format check scopes to `lib` and `test` — the brick templates are not parseable Dart.
- CI adds the `recommended` preset to the generated-project matrix.

### Fixed

- The local verify script formatted the whole repository, which always failed on the Mason
  brick templates. It now formats `lib` and `test`, exactly as CI does.

## [0.3.0] - 2026-10-21

### Added

- ADR-001 (Riverpod) and ADR-003 (go_router) with dated evidence and revisit triggers.
- New modules: `design-system`, `feature-example`, `showcase`.
- New `demo` preset: the core project plus the component showcase page.
- Single startup path: `main()` delegates to `bootstrap()`, which owns configuration and
  the provider scope.
- Design tokens (`AppSpacing`, `AppRadius`, `AppDurations`) and an expanded Material 3
  light/dark theme.
- Typed environment configuration for `APP_NAME`, `APP_ENV`, `API_BASE_URL`, and
  `FEATURE_FLAGS`; invalid values fail fast without echoing the offending value.
- Route registry (`AppRoutes`), guarded redirect extension point (`RouteRedirect`,
  `routeGuard`), and a not-found screen for unknown locations.
- Shared application state (`AppState`, `appStateProvider`) and a single root provider scope.
- Reusable widgets: primary and secondary buttons, text field, card, inline message, and
  loading/empty/error views.
- Counter feature example across the domain, data, application, and presentation layers.
- Android product flavors `dev`, `staging`, and `prod` with a per-flavor application ID
  suffix and launcher label.
- Generated-project tests for the theme, the router, the counter, and the configuration.
- A format gate for the generated projects in CI.

### Changed

- The `core` preset now includes `design-system` and `feature-example`.
- The `blank` preset lists `architecture-core` explicitly, because the base scaffold has
  always been architecture-core and the manifest must say so.
- `APP_ENV` wire names changed from `development`/`staging`/`production` to
  `dev`/`staging`/`prod` so that they match the Gradle flavor names.
- CI pins Flutter 3.47.7, adds `demo` to the generated-project matrix, and builds every
  APK with an explicit `--flavor`.
- The generator now runs the canonical Dart formatter over the generated files, so every
  generated project is format-clean whatever the brick looks like. The generator package
  depends on `dart_style` and `pub_semver`; generated applications do not.

[Unreleased]: https://github.com/Fettah010/DevFlutt/compare/v0.7.0...HEAD
[0.7.0]: https://github.com/Fettah010/DevFlutt/releases/tag/v0.7.0
[0.6.0]: https://github.com/Fettah010/DevFlutt/releases/tag/v0.6.0
[0.5.0]: https://github.com/Fettah010/DevFlutt/releases/tag/v0.5.0
[0.4.0]: https://github.com/Fettah010/DevFlutt/releases/tag/v0.4.0
[0.3.0]: https://github.com/Fettah010/DevFlutt/releases/tag/v0.3.0
