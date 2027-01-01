# modular-v0.1.0 — P0: Core primitives, schemas, and composition validator Plan

- Status: In Progress
- Prepared: 2027-01-01
- Roadmap section: post-1.0.0 modular template proposal [`docs/MODULAR-TEMPLATE-PLAN.md`](../MODULAR-TEMPLATE-PLAN.md) §2–§7, §8 phase P0
- Branch / starting commit: `work/modular-v0.1.0` from `main` / `0685535` (proposal `5583856`; plan draft `0685535`)
- Previous version: `v1.0.0` shipped 2026-12-30 at `c0d6af6` ([report](v1.0.0-report.md)); this plan starts a separate `modular` product line and does not change `v1.0.0` contracts, tags, or the released template.
- Authority note: the canonical roadmap governs through `v1.0.0` and is complete. This plan operationalizes the owner-committed modular proposal (`5583856`) for phase P0 only. Promoting the proposal to the canonical post-1.0 roadmap document is an explicit open item (§18).

## 0. Resume block

- Phase: P4 - P0 complete (T01-T05 done); draft PR #15 ready for review (no merge/tag/release in P0)
- Last completed task: T05 - docs updated (`AGENTS.md`, `CHANGELOG.md`, `docs/TESTING.md`, package/schema READMEs), living report completed with acceptance audit and E-000–E-005, proposal sketches consistent; final local verify 27/27 PASS, CI run 53190382125 on code/gate head `e7cb1d0` 41/41 jobs success (E-005)
- Next action: none within P0. After owner review: decide whether to merge PR #15 and promote `docs/MODULAR-TEMPLATE-PLAN.md` to the canonical post-1.0 roadmap; phase P1 (`modular link` graph/port resolution, source fetching, `module.lock`) is a separate plan (E-005)
- Open blockers: none. Owner instructed "start" on 2027-01-01 after reviewing the draft: P0 proceeds as planned under the committed proposal (`5583856`), with the §3 validator scope boundary, `work/modular-v0.1.0` branch + draft PR, and the `modular-v0.1.0` plan label (no tag/release in P0). Promoting the proposal into a canonical roadmap document remains a post-P0 documentation decision
- Last verified commit/commands: final candidate `e7cb1d0` (+ T05 docs commit) on `work/modular-v0.1.0` - local `.\tool\verify\verify.ps1` 27/27 PASS, exit 0 (`modular_core` 21 passed/0 skipped, `modular_cli` 149 passed/0 skipped via JSON guard; OSV 0 findings on 5 lockfiles; gitleaks 0; licence notices current 173 packages); CI run 53190382125 completed success 41/41 jobs; link check 8/8 docs files OK; path audit shows no `v1.0.0` surface changes; gate self-test observed red on discarded throwaway branch (E-004); T03 (E-003); T02 (E-002); T01 (E-001); baseline local `.\tool\verify\verify.ps1` 16/16 PASS on clean `0685535` (E-000)
- Read set: `FLUTTER-AGENT-EXECUTION-PROTOCOL.md` §§0–19; `docs/MODULAR-TEMPLATE-PLAN.md`; `docs/releases/v1.0.0-plan.md`/`report.md`; `docs/TESTING.md`; `manifests/schema/module.schema.json`; `tool/ftemplate_cli/lib/src/manifest/manifest_validator.dart`; `tool/ftemplate_cli/pubspec.yaml`; `tool/ftemplate_cli/analysis_options.yaml`; `.gitignore`; `.github/workflows/ci.yml` (generator, dependency-audit, license-inventory jobs); `tool/verify/verify.ps1`; `tool/verify/verify.sh` (OSV invocation); `tool/ftemplate_cli/tool/license_inventory.dart` (lockfile list); `AGENTS.md`; `docs/DEFERRED.md`

## 1. Outcome and success definition

Deliver the P0 foundation of the `modular` template line and pass its **L0 gate**:

1. A pure-Dart `modular_core` package with the four proposal-named primitives (`Result`, `AppError`, `Capability`, `Port`) and no Flutter, I/O, or network dependency.
2. A versioned `capability.yaml` descriptor schema plus a Dart parser/validator with actionable diagnostics.
3. A versioned `modular.yaml` composition schema plus a Dart validator with actionable diagnostics.
4. L0 schema/unit tests wired into the repository's local gate and CI, proven to fail when a schema/validator test fails.

Explicit non-outcome: P0 writes no generated output, has no CLI entry point, no `modular link`, no capability triad, and makes no token-saving, performance, or app-size claim (proposal §5 defers token claims to L5).

## 2. Current repository state, toolchain, host capability ledger, baseline

| Component | Observed 2027-01-01 |
|---|---|
| Git | `main` at `5583856` (proposal docs committed), 1 ahead of `origin/main` (`f4635f4`); tags through `v1.0.0` untouched; no `modular/` directory exists yet |
| Flutter / Dart (local) | Flutter `3.47.9` stable, Dart `3.13.7` |
| Flutter / Dart (CI) | `subosito/flutter-action@v2`, `channel: stable`, `flutter-version: 3.47.7` in every job |
| Generator package | `tool/ftemplate_cli`: `sdk: ">=3.13.0 <4.0.0"`; deps `args ^2.7.0`, `dart_style ^3.1.14`, `mason ^0.1.3`, `path ^1.9.1`, `pub_semver ^2.2.0`, `yaml ^3.1.4`; dev `lints ^6.0.0`, `test ^1.25.0`; committed lockfile |
| Scanners / CI | gitleaks 8.30.1, osv-scanner 2.7.0 (from `v1.0.0` plan; not re-probed this session); `ci.yml` has `quality`, `generator`, `generated-project-matrix`, `generated-projects`, `secret-scan`, `dependency-audit`, `license-inventory`, `android-build` jobs; OSV scans three explicit lockfiles |
| Existing schema convention | `manifests/schema/module.schema.json` (JSON Schema draft 2020-12) + hand-written `ManifestValidator` over `package:yaml`; a test keeps schema fields and validator in step |
| Host | Windows 11, PowerShell 7, git 2.56.1; `gh` authenticated; network available |

**Baseline:** exact-head `v1.0.0` evidence on `c0d6af6` (local `verify.ps1` 17/17; CI 40/40; Patrol 1/1). No pre-existing failures are known for `5583856`; its only delta is docs. A fresh local `verify.ps1` baseline is a P0 task prerequisite before the first implementation commit (record actual result, do not assume).

## 3. Research (Question | Options | Evidence + date | Finding | Decision | Validation)

| Question | Options | Evidence | Finding | Decision | Validation |
|---|---|---|---|---|---|
| Dart SDK constraint for new pure-Dart modular packages | Match generator floor; raise to local Dart | Local Dart `3.13.7` (2027-01-01); `tool/ftemplate_cli/pubspec.yaml` `>=3.13.0 <4.0.0`; CI Flutter `3.47.7` | Generator already resolves and tests on this floor; no feature need for a higher floor | Use `sdk: ">=3.13.0 <4.0.0"`; run `dart pub get --enforce-lockfile` locally and in CI; re-verify package versions at T01/T02 start (protocol §6.2, >14-day-old pins) | `dart pub get --enforce-lockfile`, analyze, test |
| YAML/schema validation approach for `capability.yaml` and `modular.yaml` | Generic JSON Schema runtime package; hand-written validator over `package:yaml`; both | Existing repo convention: `module.schema.json` + `ManifestValidator` (inspection 2027-01-01); generator deps include `yaml ^3.1.4` | Repo has a proven, dependency-free pattern: normative JSON Schema file plus hand-written Dart validation with actionable messages and a parity test | Reuse `yaml`/`test`/`lints` only; no new runtime dependency for P0; keep JSON Schema and Dart validator in step with a parity test. If a candidate new package is ever needed, complete protocol §6.4 review first | Parity test; accept/reject matrix tests; OSV/licence coverage |
| `capability.yaml` schema version field | Implicit (format version = capability `version`); explicit `schemaVersion: 1` separate from capability contract `version` | Protocol §8.3 requires schema-versioned manifests; proposal §2/§6 versions packages and ports (`AuthPort@1`) independently | Capability `version` is the capability/contract version, so it cannot also identify the descriptor format | Add explicit `schemaVersion: 1`; keep proposal §4 sketch otherwise; update the sketch in `docs/MODULAR-TEMPLATE-PLAN.md` in the same slice if wording differs (docs-vs-implementation truthfulness) | Schema test rejects missing/unsupported `schemaVersion`; docs diff |
| `modular.yaml` validator scope for P0 | Structural only; structural + cross-capability graph (port negotiation, sources resolution); full resolver | Proposal §3 (`modular link` resolves graph, writes `module.lock`), §6.5 (port negotiation fails before writing), §8 P0/P1 split | Source resolution (git/hosted fetching, path overrides, lockfile checksums) belongs to P1 `link`; P0 can validate structure and single-file descriptors without network or writes | P0 validator checks schema + descriptor-level invariants only: unique ids/keys, id/version format (`Name@int` for ports/events), source unions, required/unknown fields, CRLF/POSIX-path tolerance. Cross-capability graph, port binding, and `module.lock` are P1. Open owner confirmation (§18) | Enumerated accept/reject matrix; negative cases must fail with what/why/how-to-fix and zero writes |
| Where P0 code lives | `modular/` tree per proposal §4; inside `tool/`; separate repo | Proposal §4 tree (`modular/core/modular_core`, `modular/shell/modular_cli`, `modular/schemas` added for schema files); §3 says repos can be separate later | Proposal already places packages under `modular/` and keeps them independently testable; separate repos are a later source option, not a P0 requirement | Create `modular/core/modular_core/`, `modular/shell/modular_cli/` (library + tests only; `bin/` in P1), `modular/schemas/` | Path check; package isolation tests (`dart test` per package) |
| Plan/version label | `v2.0.0`; `modular-v0.1.0`; untagged milestone only | Existing released tags are `v*`; proposal names template `modular` and calls the plan "v2" only as its own revision | Sharing `v0.1.0`… would collide with released tags; P0 tags nothing | Use plan name `modular-v0.1.0`; P0 creates no tag/release. Actual tag namespace and first release are decided before phase P6 | No tag created in P0; owner confirm |

## 4. In scope

- `modular_core` pure-Dart package: `Result`, `AppError`, `Capability`, `Port` primitives with unit tests.
- `capability.yaml` JSON Schema + Dart descriptor model/parser/validator (including `schemaVersion: 1`).
- `modular.yaml` JSON Schema + Dart composition validator (structural and descriptor-level).
- Local + CI wiring of the L0 checks (format, `dart analyze --fatal-infos`, `dart test`, zero-test/skip guard, lockfile-enforced resolve, OSV + licence-inventory coverage of new lockfiles) with a recorded gate self-test.
- P0 documentation: package/schema READMEs, `docs/TESTING.md` commands, `AGENTS.md` active-plan pointer, `CHANGELOG.md` `[Unreleased]`.

## 5. Out of scope (features not to pull forward)

- `modular link`/`add`/`remove`/`doctor`/`graph`/`context`/`impact`/`verify` CLI commands, `module.lock`, source resolution (`path`/`git`/`hosted`), local path overrides, generated registries (P1).
- Capability triads (`auth`, `catalog`, …), contracts, frontends, backends, runtime hosts, transport modes (P2/P4), agent context ladder implementation and token measurement (P3/P5), release/RC work (P6).
- Any change to `v1.0.0` surfaces: `ftemplate` CLI, 27 module manifests, presets, generator, generated output, root Flutter app, released tags/releases.
- Flutter app code, Android builds, Patrol, iOS, Play, physical-device checks (not touched by P0).

## 6. Design / architecture (components, boundaries, contracts, fallbacks, ADR links)

```text
modular/
  core/modular_core/              # pure Dart; zero runtime deps
    lib/modular_core.dart         # barrel: Result, AppError, Capability, Port
    test/  README.md  pubspec.lock
  shell/modular_cli/              # pure Dart; lib + test only in P0 (bin/ in P1)
    lib/src/descriptors/          # capability.yaml model + parser + validator
    lib/src/composition/          # modular.yaml model + validator
    test/  pubspec.lock
  schemas/
    capability.schema.json        # JSON Schema draft 2020-12
    modular.schema.json
    README.md                     # field reference, error contract, ownership
```

Boundaries and contracts:

- `modular_core` depends on nothing (no Flutter, no `dart:io`, no packages beyond dev-deps). `modular_cli` depends on `modular_core` via a `path:` dependency (workspace-internal) plus `yaml`; no other runtime packages unless research at slice time justifies and records a review.
- `Result<T>`/`AppError`: typed success/failure values; `Result<T>` is a sealed hierarchy (`Ok<T>`/`Err<T>`) so callers get exhaustive matching, while `AppError` is a `base class` capabilities extend with their own typed errors; no provider or transport types. `Capability` and `Port`: value types for capability identity/version and versioned port references (`Name@int`), no behaviour or registry. Shapes are finalized in T01 and documented in the package README; no speculative abstractions.
- Validator contract: parse YAML strictly (no code execution, no environment interpolation, duplicate keys rejected), validate against the schema and descriptor rules, return/throw a typed failure carrying actionable messages (`what` is wrong, `why`, `how to fix`), never touch the filesystem beyond the parsed input in P0. Pure functions over strings/maps so tests are deterministic and host-independent (CRLF and POSIX/Windows-style path strings both covered).
- Schema files are the documented contract; the Dart validator is the enforcement; a parity test (same pattern as `module.schema.json` ↔ `ManifestValidator`) keeps required fields/rules aligned.
- ADRs: the modular design decisions are recorded in the owner-approved proposal (`docs/MODULAR-TEMPLATE-PLAN.md`). No new ADR is expected for P0; if T01–T03 departs from the proposal, record it in the schema README and amend the proposal or add an ADR per protocol §6.5.

## 7. Tasks

| ID | Task | Wave | Deps | Risk | Likely paths | Definition of done | Verification |
|---|---|---|---:|---|---|---|---|
| T01 | `modular_core` package and primitives | 1 | — | R2 | `modular/core/modular_core/**` | Pure-Dart package `modular_core` (`sdk >=3.13.0 <4.0.0`, dev deps `lints`/`test`), barrel exports `Result`, `AppError`, `Capability`, `Port`; unit tests for success/failure paths, exhaustive error typing, value semantics, port/capability version parsing; README states primitives and non-goals; committed `pubspec.lock`; zero Flutter/I/O/network imports | V0/V1: `dart pub get --enforce-lockfile`, `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos`, `dart test` (non-zero count, 0 skips); import-absence check |
| T02 | `capability.yaml` schema + descriptor validator | 1 | T01 | R2 | `modular/schemas/capability.schema.json`, `modular/schemas/README.md`, `modular/shell/modular_cli/**` | Schema (draft 2020-12) and Dart parser/validator for `capability.yaml` per proposal §4 (`id`, `version`, `schemaVersion: 1`, `parts`, `provides`, `consumes`, `configKeys`, `permissions`, `tests`, `agent`); rejects unknown/missing fields, bad ids/versions, invalid `Name@int` port/event ids, duplicate entries, invalid parts with actionable messages; parity test schema↔validator | V1: enumerated accept/reject matrix (assert cases listed == cases run, 0 skipped), parity test, format/analyze/test |
| T03 | `modular.yaml` schema + composition validator | 2 | T02 | R2 | `modular/schemas/modular.schema.json`, `modular/schemas/README.md`, `modular/shell/modular_cli/**` | Schema and Dart validator for proposal §3 composition (`composition`, `capabilities[]` with per-part `path`/`git`/`hosted` sources, `runtime`); rejects missing/unknown fields, duplicate capability ids, invalid id/version/source-union combinations, empty capability list/parts, bad runtime value; scoped per §3 finding (no graph resolution/writes); actionable messages; parity test | V1: enumerated accept/reject matrix (listed == run, 0 skipped), parity test, CRLF/windows-path cases, format/analyze/test |
| T04 | Wire L0 gate into local verify + CI, gate self-test | 2 | T01–T03 | R2 | `.github/workflows/ci.yml`, `tool/verify/verify.ps1`, `tool/verify/verify.sh`, `tool/ftemplate_cli/tool/license_inventory.dart`, `THIRD-PARTY-NOTICES.md` (only if inventory changes) | New CI job(s) resolve both modular packages with `--enforce-lockfile`, format-check, `dart analyze --fatal-infos`, run `dart test` with a non-zero-executed/zero-skip guard; local verify scripts run the same checks and propagate failures; new lockfiles added to OSV scans in CI and scripts and to the licence-inventory lockfile list; existing gates unchanged or stronger; forbidden-dependency/import check for `modular_core` (no `flutter`/`package:flutter`, no `dart:io`); gate self-test on a throwaway branch (deliberately failing schema test + analyzer error) observed red, then discarded | V1: run checks locally on branch + observe CI run completed green; record gate self-test failure evidence; existing `verify.ps1`/CI pass on candidate |
| T05 | P0 docs and handoff metadata | 3 | T01–T04 | R1 | `modular/core/modular_core/README.md`, `modular/schemas/README.md`, `docs/TESTING.md`, `AGENTS.md`, `CHANGELOG.md`, `docs/MODULAR-TEMPLATE-PLAN.md` | Docs match actual files/commands verbatim (links resolve, commands copy-pasteable); `docs/TESTING.md` gains modular commands; `AGENTS.md` points to the active plan; `CHANGELOG.md` `[Unreleased]` notes P0 additions; proposal sketch updated where `schemaVersion`/naming differs; living report `docs/releases/modular-v0.1.0-report.md` complete for P0 (skeleton created at Ready per protocol §13) | V1: Markdown link check, command check, docs-vs-tree diff; report acceptance table complete |

## 8. Acceptance criteria

| ID | Observable criterion | Evidence required | Gate |
|---|---|---|---|
| AC1 | `modular_core` exists as a pure-Dart package exporting `Result`, `AppError`, `Capability`, `Port`; unit tests pass with non-zero executed count and 0 skips; no Flutter/I/O/network imports | T01 test log + import check | V1/V2 |
| AC2 | `capability.yaml` schema and validator accept valid descriptors and reject every enumerated invalid case with actionable what/why/how-to-fix messages; schema↔validator parity test passes | T02 matrix log (enumerated == run), parity test | V1/V2 |
| AC3 | `modular.yaml` schema and validator accept valid compositions (path/git/hosted sources, runtime) and reject every enumerated invalid case with actionable messages; parity test passes; CRLF tolerance proven | T03 matrix log (enumerated == run), parity test | V1/V2 |
| AC4 | L0 gate runs in local verify scripts and CI with lockfile-enforced resolve, format, analyze `--fatal-infos`, zero-test/skip guard, and new lockfiles covered by OSV + licence inventory; gate self-test observed red on a throwaway branch | T04 logs, gate self-test record, CI run ID, `verify.ps1` output | V2 |
| AC5 | No `v1.0.0` surface is modified: generator suite still passes, no changes under `bricks/`, `manifests/`, `tool/ftemplate_cli/lib`, root `lib/`, `android/`; existing CI jobs remain green | `git diff` path audit; generator suite result; CI run ID | V2 |
| AC6 | Docs and changelog match the actual tree and commands; links resolve; proposal updated for any schema delta; report skeleton exists | Link/command check output; diff review | V1/V2 |

## 9. Claim ledger

| Claim | Supporting evidence |
|---|---|
| "`modular_core` provides Result/AppError/Capability/Port as a pure-Dart package" | AC1 tests + import check |
| "Capability and composition descriptors are validated with actionable diagnostics before any consumer uses them" | AC2/AC3 enumerated matrices (N listed = N run, 0 skipped) |
| "The L0 gate is enforced locally and in CI and was proven to fail" | AC4 self-test record + completed CI run ID |
| "P0 does not alter the released `v1.0.0` template or contracts" | AC5 path audit + green existing CI jobs |
| **Explicit non-claims:** no token savings, no performance/size numbers, no generated-app evidence, no release/tag | L5/L3/L4/P6 are later phases; no tag created in P0 |

## 10. Change-impact → gate selection for this milestone; matrix definition and coverage method

- New pure-Dart packages/schema (`modular/**`): V0 format/analyze on touched packages; V1 `dart pub get --enforce-lockfile`, format check, `dart analyze --fatal-infos`, focused `dart test`, matrix count guard; V2 full local `verify.ps1` + full CI run.
- CI/verify scripts (`ci.yml`, `verify.ps1/.sh`, `license_inventory.dart`): V1 run on branch + **gate self-test** (protocol §9.2) — deliberately failing schema test and analyzer error on a throwaway branch must turn the gate red; V2 full CI green with new jobs executed.
- Lockfiles/dependency inventory: V1 lockfile-enforced resolve + analyze + tests; V2 OSV scan of all lockfiles + licence inventory check.
- Docs only: V1 link/anchor + command/docs-vs-tree check.
- **V3 release gate: N/A in P0** — P0 creates no tag, release, or stable claim (protocol §12.4); the modular release gate is phase P6.
- **Matrix definition (L0):** positive and negative YAML fixtures per schema, each named in a Dart test table with an asserted expected error category; test asserts enumerated case count == executed count and 0 skipped (same zero-test discipline as the generated-project matrix). No generated-project build matrix applies because P0 generates nothing.

## 11. Performance and size plan

N/A: P0 ships no runtime app surface, generated output, or device path. No size/startup/jank measurement is meaningful. `modular_core` has zero runtime dependencies by design; dependency footprint is recorded in the lockfiles and licence inventory rather than presented as a performance claim.

## 12. Security, privacy, accessibility, localization notes

- No secrets, credentials, network calls, telemetry, or user data; parsers run locally over files. YAML input is treated as untrusted: reject duplicate keys/unknown fields, never evaluate or interpolate, no arbitrary file resolution in P0.
- `modular_core` must stay free of I/O, Flutter, and platform APIs (import-absence check in CI).
- Accessibility/localization: N/A (no UI or user-facing strings).

## 13. Dependency / license / security impact

- P0 adds no runtime dependency to existing packages. New modular packages use `yaml` (already locked in the generator at `^3.1.4`), dev `test ^1.25.0` and `lints ^6.0.0`; exact resolved versions are recorded in committed `pubspec.lock` files after a fresh check at T01/T02 (protocol §6.2). Any further package requires a §6.4 review before use.
- New lockfiles must be added to OSV scanning (CI + local scripts) and to `license_inventory.dart`'s lockfile list so `THIRD-PARTY-NOTICES.md` remains complete; regenerate notices only if the inventory check reports a change.
- Secret scanning covers the new files through existing gitleaks history/working-tree runs; no signing material or secrets are introduced.

## 14. Documentation and examples to update

`modular/core/modular_core/README.md`; `modular/schemas/README.md`; `docs/TESTING.md` (modular commands and L0 gate); `AGENTS.md` (active-plan pointer); `CHANGELOG.md` `[Unreleased]`; `docs/MODULAR-TEMPLATE-PLAN.md` (schema sketch delta, if any); `docs/releases/modular-v0.1.0-report.md` (living report skeleton). No change to README quickstart, `docs/COMPATIBILITY.md`, or generated-app docs.

## 15. Risks and mitigations; rollback/recovery

| Risk | Mitigation |
|---|---|
| Schema churn once P1/P2 triads exist | Version descriptors with `schemaVersion: 1`; keep P0 fields to proposal §4/§3; unknown fields fail safely; amend via plan/§7.3 |
| Core primitives grow into a framework | Hard boundary to the four proposal primitives; no registry/serialization/I/O; review against protocol §2.10 |
| New lockfiles escape OSV/licence coverage | T04 explicitly adds both lockfiles to OSV scripts/CI and licence inventory; verified by inventory check + scan logs |
| CI/verify edits weaken an existing gate | Keep existing steps untouched or stronger; gate self-test; diff review of scanner invocations |
| `modular_core` accidentally gains Flutter/I/O imports | Import-absence check in T04 |
| Windows/POSIX drift in validator behaviour | Pure functions over strings/maps; CRLF and path-string cases in T02/T03 matrices |
| Baseline drift from `v1.0.0` | Fresh local baseline before first implementation commit; investigate any failure before proceeding |

Rollback: revert only P0 commits on a new commit (delete `modular/` and P0 workflow/script edits); no published tag/release exists for the modular line, and `v1.0.0` at `c0d6af6` is untouched. Recovery path: `main` remains at `5583856` until the first P0 slice lands on `work/modular-v0.1.0`.

## 16. Git, PR, and release plan; owner-action register

- Branch `work/modular-v0.1.0` from `5583856`; small Conventional Commit slices per task; push and open a draft PR after the first green slice (protocol §12.2) unless the owner directs work on `main` as with `v1.0.0`.
- No tag, GitHub Release, or package publication in P0. Plan/schema docs commit is docs-only. Records every claim with evidence.
- **Owner actions / confirmations:** (1) confirm the proposal is the governing post-1.0 roadmap and whether to promote it into a canonical roadmap document; (2) confirm P0 validator scope boundary; (3) confirm branch/PR approach vs `main`; (4) confirm `modular-v0.1.0` plan label and future tag namespace before P6. Existing owner actions from `v1.0.0` (physical device, Play internal track, production signing, human review, Firebase Console) remain open and unrelated to P0.

## 17. Deferred work

Unchanged `docs/DEFERRED.md` entries (post-1.0.0 `v1.0.0`-line items: Flutter upgrade, iOS generation, auth forms, social/MFA, extra provider services, response cache, exhaustive matrix, Patrol generated projects, release workflow Git identity). Modular P1+ items (CLI commands, link/resolution, lockfile, triads, hosts, context ladder, token measurement) are governed by `docs/MODULAR-TEMPLATE-PLAN.md` §8 and are not pulled into P0.

## 18. Plan-readiness checklist (§7.2)

- [x] Milestone confirmed against roadmap, live tags/releases, previous report — `v1.0.0` complete and release verified; **post-1.0 authority**: proposal committed (`5583856`), owner instructed "start" on 2027-01-01 (P0 proceeds as planned under the proposal; canonical-roadmap promotion remains a post-P0 documentation decision)
- [x] Repo state, toolchain, host capability ledger recorded; fresh local baseline `verify.ps1` 16/16 PASS on clean `0685535` (E-000; 14 `Invoke-Check` entries + `dependency_audit` + `release_permissions`)
- [x] Material decisions dated with evidence and recommendation (§3; owner instructed start 2027-01-01 confirming scope boundary, branch, and label; dependency constraints match the generator's locked set and resolve fresh in T01 lockfile)
- [x] Every task maps to P0 scope, an acceptance criterion, and a risk tier
- [x] Every acceptance criterion has a verification method and gate; V3 explicitly N/A with reason
- [x] Matrix, security/licence/dependency, and documentation impacts considered; performance N/A with reason
- [x] Risks, rollback/recovery, and owner actions defined
- [x] Plan does not change `v1.0.0` contracts, tags, architecture, or dependency policy; no release in P0

## 19. Progress log (append-only)

| Date | Phase | Result | Evidence |
|---|---|---|---|
| 2027-01-01 | P0 (light) | Committed pre-existing untracked proposal docs (`docs/MODULAR-TEMPLATE-PLAN.md`, `docs/visualizations/modular-graph.html`) as `5583856` on `main` (ahead of `origin/main` by 1, not yet pushed); confirmed `v1.0.0` tag/release/template flag remotely; inspected repo conventions and CI/verify entry points for P0 grounding. No code changed. | `git show --stat 5583856`; `gh release list`; `gh repo view`; Flutter `3.47.9` / Dart `3.13.7` |
| 2027-01-01 | P2 | Drafted this plan (Status: Draft, uncommitted for review). | this file |
| 2027-01-01 | P2 | Owner instructed "start"; plan readied (Status: In Progress, §18 checklist passed), branch `work/modular-v0.1.0` created from `0685535`, report skeleton created. Fresh local baseline `verify.ps1` 16/16 PASS on clean `0685535`. | E-000; branch/status output; `b7e82a9` |
| 2027-01-01 | T01 | Complete locally - `modular/core/modular_core` pure-Dart package: barrel exports `Result` (sealed `Ok`/`Err`), `AppError` (base class), `Capability`, `Port` (`Name@int` parse/format); 21 tests across 5 files incl. source-policy test forbidding `dart:`/`package:` imports in `lib/`; README + committed lockfile (lints 6.1.0, test 1.34.0, yaml 3.1.4 resolved as dev/transitive). | E-001; T01 slice commit |
| 2027-01-01 | T02 | Complete locally - `modular/schemas/capability.schema.json` (draft 2020-12), `modular/schemas/README.md`, and `modular/shell/modular_cli` (`CapabilityDescriptorValidator.parseYaml`/`validate`, typed immutable model, `SchemaError`/`ValidationIssue` with paths and fix guidance). 44-case accept/reject matrix (4 accept incl. CRLF, 40 reject) self-checks listed==run; schema parity and model tests. Proposal §4 sketch updated with `schemaVersion: 1`. | E-002; T02 slice commit |
| 2027-01-01 | T03 | Complete locally - `modular/schemas/modular.schema.json` (draft 2020-12), `CompositionValidator.parseYaml`/`validate` with strict `path`/`git`/`hosted` source unions, unique ids, contract-required rule, runtime enum, and immutable model (`ModularComposition`, `CapabilityComposition`, `PartSource`, `CompositionRuntime`); shared `isSafeRelativePath` helper. 63-case matrix (6 accept incl. CRLF, git file/scp/ssh URLs; 57 reject incl. Windows path/drive/backslash cases) self-checks listed==run; 9 schema parity checks; 4 model tests. `modular.yaml` sketch updated with `schemaVersion: 1` and runtime values. | E-003; T03 slice commit |
| 2027-01-01 | T04 | Complete locally - `tool/verify/verify.ps1`/`verify.sh` add 11 modular checks (lockfile-enforced resolve, format, `--fatal-infos` analyze, JSON test-result guard, `modular_core` dependency policy) and include both modular lockfiles in OSV; CI adds `Modular L0 gate` job, OSV lockfiles, and licence-inventory resolution; `license_inventory.dart` lockfile list extended and `THIRD-PARTY-NOTICES.md` regenerated (173 packages, `--check` green). Gate self-test on discarded `tmp/gate-self-test` branch (schema parity break + unused analyzer warning) observed red: `verify.ps1` exit 1 with `modular_cli_analyze` and `modular_cli_test` failing. Candidate CI run on `86db1ae` succeeded for `Modular L0 gate`, `Dependency audit`, `Licence inventory`, `Generator package`, generated matrix jobs and Android builds, but exposed that root `flutter analyze` walks `modular/` on a clean runner without nested package configs; fixed by adding `- modular/**` to root `analysis_options.yaml` (`e7cb1d0`), consistent with the existing `tool/**` exclusion and each package's own `--fatal-infos` analyze gate. | E-004; commits `86db1ae`, `e7cb1d0` |
| 2027-01-01 | T05 + final | Complete - docs updated (`AGENTS.md`, `CHANGELOG.md`, `docs/TESTING.md`, READMEs), living report completed (acceptance audit AC1–AC6, E-000–E-005, git/channel table, reproduction); plan resume block finalized. Final local verify 27/27 PASS; CI run 53190382125 on `e7cb1d0` completed success 41/41 jobs (including `Modular L0 gate` and all generated-project matrix jobs); link check 8/8 docs files OK; path audit no `v1.0.0` surface changes; draft PR #15 open, no tag/release. | E-005 |
