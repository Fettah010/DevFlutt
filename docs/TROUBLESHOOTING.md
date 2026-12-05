# Troubleshooting

## Generator selection errors

The generator validates the full module graph before writing project files. Read the diagnostic's
module IDs and resolve the selection before retrying.

- **Missing prerequisite:** select the module that requires it; the generator normally adds
  prerequisites automatically. For direct manifest work, declare the correct `requires` edge.
- **Conflicting modules:** choose one provider or adapter where the manifest says they conflict.
  Authentication (`--auth`) and backend (`--backend`) are independent, but only one of each can
  be selected.
- **Unsupported platform:** remove Android-only modules from an iOS selection. A module's
  supported platforms are listed in `docs/MODULES.md` and its manifest.
- **Unknown capability or provider:** check the supported IDs and capability list in the module
  manifest. The generator rejects unsupported capabilities instead of silently substituting one.
- **Manifest validation fails:** check required fields, unique IDs, dependency syntax, and that
  every declared output path matches an actual brick template. Run `ftemplate validate` on the
  manifest for detailed diagnostics.

## Generated project does not resolve or build

Run commands from the generated project directory and keep the generated `pubspec.lock` when
building an application:

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter build apk --debug --flavor dev
flutter build apk --release --flavor prod
```

- **Flutter cannot choose a variant:** every Android build must specify `--flavor dev`,
  `--flavor staging`, or `--flavor prod`.
- **Missing generated localization code:** when `localization` is selected, run
  `flutter gen-l10n` after `flutter pub get`.
- **Missing Drift source:** when editing a `local-database` schema, regenerate with
  `dart run build_runner build`; inspect and commit generated source as required by the module
  guide.
- **Android SDK or Java mismatch:** use the tested versions in
  [`COMPATIBILITY.md`](COMPATIBILITY.md). Run `flutter doctor -v` and confirm Flutter is using
  JDK 17 and an installed Android SDK matching the configured compile SDK.
- **No device found:** builds and widget tests do not require a device; `flutter run`, Patrol, and
  Android integration tests do. Start an emulator or connect and authorize a device, then check
  `flutter devices`.
- **Disk full during Gradle:** check the free space on the project and Gradle-cache drives. Gradle
  and Flutter create large temporary intermediates; free space or move the generated project and
  Gradle cache to a drive with room, then retry.
- **Kotlin plugin compatibility warning:** Flutter may warn about third-party plugins that still
  apply the Kotlin Gradle Plugin. A warning is not by itself a failed build; check the command's
  final exit status and compare with the pinned toolchain before changing Gradle configuration.

## App behavior or provider setup

- **Firebase/Supabase starts without config:** add the setup files or environment values required
  by the selected provider guide. Never put service-role keys or other server secrets in the app.
- **Provider tests pass but sign-in fails against a real service:** generated tests use fakes and
  do not verify project credentials, provider console settings, redirect URLs, or live network
  behavior. Verify each against the provider's setup guide and a dedicated test project.
- **Notification permission is absent:** Android 13+ permission is requested only after an
  explicit app action. A declined permission or device-level notification setting can prevent
  display; notification scheduling is not proof of delivery.
- **Background task did not run on time:** WorkManager is best-effort and subject to Android
  constraints, battery policy, and system scheduling. It is not an exact timer.
- **Play update is unavailable:** the Play API requires an eligible installation from Google Play
  and an update configured for that tester. The listing fallback does not simulate an in-app
  update.
- **Generated app lacks upstream changes:** generated projects are snapshots. Compare with the
  current template using [`UPGRADING.md`](UPGRADING.md) and adopt changes deliberately.

## Report a reproducible problem

Include the DevFlutt commit or release, Flutter/Dart/JDK/Android SDK versions, selected preset and
modules, exact command, complete error output, and whether the issue reproduces in a freshly
generated project. Remove credentials, tokens, personal data, and signing material before sharing
logs. See [`CONTRIBUTING.md`](../CONTRIBUTING.md) for the project workflow.
