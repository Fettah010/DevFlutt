# Releasing

DevFlutt uses SemVer and publishes pre-releases until `v1.0.0`. Release order and scope are
defined by the [canonical roadmap](../Flutter-Android-App-Template-Roadmap-v0.1.0-to-v1.0.0.md);
process rules are in the [agent execution protocol](../FLUTTER-AGENT-EXECUTION-PROTOCOL.md).

## Versioning and frozen contracts

- Keep the version consistent across `pubspec.yaml`, `tool/ftemplate_cli/lib/src/version.dart`
  (used by `ftemplate version` and generated `.devflutt.yaml`), `CHANGELOG.md`, the tag, and
  release notes. `tool/ftemplate_cli/test/version_test.dart` enforces this.
- During `v0.11.0` (RC and freeze), CLI flags, module IDs, manifest schema, presets,
  generated layout, config keys, dependencies, and SDK constraints are frozen. `contract_freeze_test.dart`
  guards the public surface. Any change to the frozen surface restarts RC validation.
- Breaking changes after `v1.0.0` require a major version or a documented migration policy.

## Release gates

1. **P2 Plan:** `docs/releases/<version>-plan.md` with a Resume block and readiness checklist
   passes before implementation. Create `docs/releases/<version>-report.md` as a living
   evidence ledger.
2. **V2 milestone gate:** local `.\tool\verify\verify.ps1` (or `./tool/verify/verify.sh`),
   static 33-case generated-project matrix guard, full generator/app tests, Android debug and
   release builds, gitleaks history + worktree, OSV on committed lockfiles, license inventory,
   and release permission check.
3. **V3 exact-candidate gate:** run on the exact commit to be tagged from a clean checkout;
   require completed green CI (including all 33 generated-project jobs) and API 35 Patrol,
   with non-zero executed test counts and no unexpected skips. Re-run transient Maven Central
   HTTP 429 failures on unchanged source and record attempt IDs; never weaken a check.
4. **Documentation gate:** README quickstart works verbatim without private credentials;
   docs match actual generated output; limitations are disclosed and do not contradict claims.

No tag or release is created while a required gate is failed, unobserved, or blocked.

## Tags, assets, and channels

- Tag `v<version>` only at the exact verified commit; never move, replace, or delete a
  published tag. Pre-1.0 and RC iterations are GitHub **pre-releases**; `v1.0.0` is a normal
  (non-pre-release) GitHub Release.
- At `v1.0.0`, verify the GitHub template-repository flag is enabled (`isTemplate: true`)
  and that all documented limitations and owner actions are disclosed in the release notes.
- GitHub releases currently publish source and evidence, not Play-uploaded or production-signed
  binaries. If artifacts are attached, build them with documented reproducible commands and
  record SHA-256 checksums.
- Report local commit, pushed branch/PR/merge, CI/Patrol, tag, and GitHub Release separately.
- The GitHub template-repository flag is an owner action (`gh repo view --json isTemplate`);
  verify it before `v1.0.0`.

## Rollback and correction

A fix after a failed gate goes on a **new commit** and reruns the full V3 gate — do not patch
and retag. Recovery preserves history: revert only the offending commits, never rewrite shared
history or remove published tags/releases. Record every limitation and owner action in the
version report and `docs/DEFERRED.md`.
