# Deferred backlog

Out-of-scope discoveries, recorded rather than implemented. Every entry names the problem,
the evidence, the value, the likely milestone, the dependencies, and the risk.

## The authentication form and its states

Problem: an application with an authentication adapter has no way to sign in. The
contract provides the operations, but there is no form, no validation, and no busy,
success, failure, offline, or recovery state.
Evidence: the road map §6.2 requires that auth forms have validation, busy, success,
failure, offline, and recovery states, and that the UI must not treat local form
validation as server security. The `v0.9.0` milestone covers "polished UI states" and
lists the form fields among the core UI components.
Value: an application can reach a signed-in state without writing its own form, and the
states are consistent across providers.
Likely milestone: unscheduled (not delivered in v0.9.0 or v0.10.0).
Depends on: `auth-core` and one adapter; the design-system module for the widgets.
Risk: low. The form is a thin layer over the adapter, and the contract already defines
the failure cases it has to show.

## Social sign-in

Problem: no adapter can sign a user in with Google, Apple, Facebook, or another social
provider.
Evidence: each social provider needs provider-console setup, platform-specific
configuration, and a redirect that only the developer can choose. The road map §6.2 makes
social sign-in an opt-in subfeature for that reason, and the `v0.5.0` Implement list
requires the subfeature only "where the provider path can be tested/documented
correctly". The capability descriptor reports `social-sign-in` as unsupported for every
adapter.
Value: applications that need social sign-in get a tested path rather than an untested
one.
Likely milestone: unscheduled.
Depends on: the `google_sign_in` package, a deep-link scheme, and provider-console
configuration that cannot be exercised in CI.
Risk: medium. A social sign-in path that is not exercised against the real provider is
easy to get wrong, and the failure is silent until a user tries it.

## Multi-factor authentication, phone sign-in, and anonymous sign-in

Problem: the authentication contract does not model them, although Firebase and Supabase
support them.
Evidence: the `v0.5.0` exit criteria name the operations the milestone must cover, and
these are not among them. The contract is deliberately small.
Value: applications that need a second factor can add it without a contract change.
Likely milestone: unscheduled.
Depends on: a contract change, which is a public-surface change.
Risk: medium. Multi-factor authentication has a recovery path and a re-enrolment flow, and
the contract has to model them or the feature will be pushed into feature code.

## Firebase and Supabase services beyond the first data adapters

Problem: the first data-backend milestone does not implement Firebase Storage/Realtime/
Analytics or Supabase Storage/Realtime/Edge Functions/Analytics.
Evidence: the v0.9.1 scope implements Firebase Firestore and Supabase Postgres/PostgREST
only, each as an explicit capability; it adds no universal backend abstraction and does
not select adjacent provider services implicitly.
Value: applications that need an additional provider service can add it through a
separately tested, capability-specific module.
Likely milestone: after v1.0.0, only when a concrete use case and package/toolchain
compatibility are demonstrated.
Depends on: provider-specific package and license review, secure configuration, explicit
compatibility contracts, and server-side security documentation.
Risk: medium. Every additional service brings its own permissions, security rules,
authorization boundary, pricing, and live-provider test requirements.

## The response cache and the token-storage policy

Problem: the reference sample has no generic authenticated-response cache, and its
persistence policy applies only to the sample's notes.
Evidence: ADR-004 deferred response-cache behavior to v0.7.0. The v0.7 persistence and
offline sample states its own expiration, invalidation, offline
behaviour, and what is safe to persist.
Value: a networked application can cache without guessing.
Likely milestone: future; v0.7.0 delivers a bounded local-first notes example, not a generic
authenticated-response cache.
Depends on: a separate cache policy and implementation.
Risk: low.

## The exhaustive built module-combination matrix

Problem: the generated-project matrix covers 33 risk-selected cases (all six named presets,
every auth/backend pair, standalone modules, and maximum Android compositions), not full
builds of every graph-compatible module pair.
Evidence: `tool/verify/generated_project_matrix.json` enumerates the required CI cases.
`v0.10.0` completed exhaustive **static** classification of all 351 module pairs
(347 graph-compatible, 4 conflict-rejected) in generator tests; static pair coverage is
not full generated-project builds.
Value: a reviewer knows exactly which combinations are built and which are only statically
resolved.
Likely milestone: unscheduled (post-v1.0.0 if demand justifies CI time).
Depends on: additional emulator/CI capacity for hundreds of generated builds.
Risk: low, as long as the gap is stated rather than implied away.

## Patrol coverage for generated projects

Problem: Patrol currently exercises the reference app, not every generated preset or
module composition.
Evidence: the reference Patrol workflow now launches the actual DevFlutt app, while the
former matrix used a synthetic widget. Generated-project native UI coverage needs a
harness that launches each generated app's own entry point.
Value: UI behavior can be proven for generated output without presenting a synthetic test
as product evidence.
Likely milestone: unscheduled (not delivered in v0.10.0 integration hardening).
Depends on: a generated-project Patrol harness that uses the generated test bundle and
Android host configuration.
Risk: medium. Running a full generated UI matrix adds emulator time and maintenance; keep
the fast generator build/test matrix as the baseline.

## Scheduled v0.7.0 release workflow lacks Git identity

Problem: `.github/workflows/release-v0-7-0.yml` still cannot create its annotated tag on
its own because its Git runner has no committer identity configured.
Evidence: GitHub Actions run
[40537208016](https://github.com/Fettah010/DevFlutt/actions/runs/40537208016) failed at
the tag step with `fatal: empty ident name`; the `v0.7.0` tag and pre-release were later
published and verified at `e3584db`.
Value: scheduled releases can complete without relying on a separate manual recovery.
Likely milestone: maintenance before the next release workflow is used.
Depends on: the release workflow's Git tag creation and repository identity policy.
Risk: low for the already-published v0.7.0 release; medium for a future release if the
workflow still attempts to create a tag without configuring an identity.

## Physical-device and Play-track verification

Problem: generated-project checks and emulator runs cannot prove repeated physical-device
performance/lifecycle behavior or a real Play in-app update flow.
Evidence: `v0.8.0` recorded owner confirmation of device/Play checks as an attestation; the
exact-head `v0.10.0` evidence report lists Play internal-track updates, physical-device
lifecycle and repeated performance samples as **Not run**, with API 35/36 emulator and
fake-backed tests only.
Value: confirms permission prompts, notification tap routing, background execution, and
Play update behavior beyond fake-backed tests and build-time evidence.
Likely milestone: Owner action before `v1.0.0` stable claims.
Depends on: a signed build published to a Google Play internal-testing track and an
owner-provided Android device with repeated performance samples.
Risk: high; stable claims must stay limited to observed evidence until these run.

## Generator failure-path and dry-run completeness

Problem: `--force` deletes the destination before the temp→destination move, so a failed
move can destroy existing user data; `--dry-run` omits the planned file list and overwrite
status; malformed `.devflutt.yaml` or `FileSystemException` can escape with a stack trace
instead of an actionable exit code.
Evidence: independent second-pass review of `v0.11.0-rc.1` (2026-12-29),
`tool/ftemplate_cli/lib/src/cli/commands/create_command.dart:161-205`,
`generation_engine.dart:147-156`, `template_metadata.dart:51-60`.
Value: stronger safe-overwrite guarantee and truthful dry-run/diagnostics.
Likely milestone: v1.0.0 hardening (with regression tests; changes generated/CLI behavior,
so restarts RC validation).
Depends on: backup-and-restore rename strategy and dry-run file-list comparison tests.
Risk: medium; must not weaken existing overwrite protections.

## Auth adapter hardening

Problem: several R3 edge cases remain: Firebase `_onUserChanged` launches an unawaited
closure without error handling; Firebase/Supabase port adapters catch only SDK exceptions,
so other platform/network errors can escape the sealed `AuthError` contract; a refresh
failure followed by a secure-store clear error can leave stale `authenticated` state;
`rest_session_codec.dart` accepts an unparsable `expiresAt` as "never expires" and uses
unchecked casts; `auth_route_redirect.dart` double-decodes the `redirect` query parameter;
`port.currentUser!` is dereferenced after `await` in Firebase/Supabase `refreshSession()`;
`RestAuthAdapter.signOut()` skips local clearance on non-`AuthError` port failures.
Evidence: independent second-pass review of `v0.11.0-rc.1` (2026-12-29); file and line
references in `docs/releases/v0.11.0-report.md`.
Value: fail-closed auth/session behavior under malformed storage, concurrency, and
provider failure.
Likely milestone: v1.0.0 hardening (restarts RC validation because generated code changes).
Depends on: shared contract-test fakes injecting non-SDK exceptions and malformed sessions.
Risk: high for auth correctness; requires failing tests first and matrix revalidation.

## Manifest-to-native declaration parity

Problem: `backend-firestore.yaml` declares `nativeChanges.android: []` although generation
injects a Gradle namespace hook; `background-work.yaml` declares three permissions that
are contributed by plugin manifest merge rather than emitted into the main manifest;
`auth-core.yaml` outputs lists two non-existent filenames.
Evidence: independent second-pass review of `v0.11.0-rc.1` (2026-12-29),
`manifests/modules/*.yaml`, `tool/ftemplate_cli/test/generation_engine_test.dart:607-609`.
Value: dry-run summaries and module manifests exactly describe generated native changes.
Likely milestone: v1.0.0 hardening (manifest/CLI output changes restart RC validation).
Depends on: manifest-vs-brick parity test and dry-run output assertions.
Risk: low; no current permission leak, but documentation accuracy is a v1.0.0 criterion.
