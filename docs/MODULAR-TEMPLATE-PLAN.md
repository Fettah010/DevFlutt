# Modular Template: Design and Delivery Plan (v2)

- Status: Proposal (design complete; no implementation started)
- Prepared: 2026-12-30
- Supersedes: v1 draft of this document (single `contracts` package, monorepo package-per-module)
- Owner request: a new template named `modular`, oriented to AI coding agents, efficiency and speed, low context-token usage, well structured, with independent frontend/backend modules that can run anywhere and be developed separately, and are easy to remove or plug back in. Now revised to be **more modular, easier to develop on, and easier to scale**.
- Relationship to DevFlutt `v1.0.0`: post-1.0.0 product proposal. It does not alter released contracts, tags, or the `v1.0.0` roadmap. Visualization: [`docs/visualizations/modular-graph.html`](visualizations/modular-graph.html).

## 1. Measured baseline and v1 draft critique

Facts measured from this repository on 2026-12-30:

| Surface | DevFlutt `v1.0.0` | Consequence |
|---|---:|---|
| Brick templates | 185 files, 154 Dart, 12,687 lines | One conditioned template tree for all features |
| Central generation flags | 35 `has*` flags in `generation_engine.dart` | Module knowledge concentrated outside modules |
| Module manifests | 27 YAML files + schema | Manifest, brick files, native changes, and tests separated |
| Generator CLI | 20 files, 1,906 lines | Composition must be understood before changing a module |
| Docs | 73 Markdown files, ~10,040 lines | High discovery cost to find the relevant contract |
| Largest generated output | 144 files (`full` preset) | All selected features mixed into one app tree |

**Critique of the v1 draft of this plan** (why it was not modular enough):
1. One `modular_contracts` package still created a central bottleneck; every capability change risked touching shared contracts.
2. Keeping all modules inside one workspace tree still coupled development history and versioning, even if imports were clean.
3. Frontend and backend were paired only by convention, not by a single owning capability descriptor.
4. There was no scaled agent entry point: an agent still had to discover which module to read before loading `module.json`.
5. There was no explicit impact scope, so `modular verify` risked becoming another full-suite command.

**v2 answer:** split contracts per capability, make each module an independently versioned package (composed by manifest, not by folder), bind each capability's contract + frontend + backend with one `capability.yaml`, add a tiered context ladder, and compute exact impact scope for verification.

## 2. Core concept: capability triads

A **capability** is the unit of product value (for example `auth`, `catalog`, `cart`, `settings`, `notifications`). Each capability owns three independent packages plus one descriptor:

```text
capabilities/auth/
  capability.yaml          # single source of truth for this capability
  contract/                # tiny Dart package: ports, errors, events, versioned API
    pubspec.yaml  lib/  test/
  frontend/                # Flutter package: screens and state, depends on contract only
    pubspec.yaml  lib/  test/
  backend/                 # pure Dart package: implementation behind the contract
    pubspec.yaml  lib/  test/
  AGENT.md                 # <= 1 page: invariants, slices, commands, do-not-touch
  README.md                # setup, limits, removal behaviour
```

Rules:
- `contract/` depends on `core` primitives only. `frontend/` and `backend/` depend on their capability's `contract/` and declared shared packages, **never on each other and never on another capability's package**.
- A capability can ship only `contract + frontend` (pure local UI), only `contract + backend` (headless service), or all three. The descriptor declares which parts exist.
- Versioning is per package (`AuthContract@1`, `AuthFrontend@1.2`, `AuthRest@1.0`). The registry resolves compatible versions before writing anything.
- Adding capability N requires editing zero existing capabilities; only `modular.yaml` and generated registries change.

## 3. Independent development and deployment ("run anywhere")

**Separate repositories, one composition.** Each package in a capability can live in its own Git repository or local folder. `modular.yaml` declares sources and pinned versions:

```yaml
schemaVersion: 1
composition: shop
capabilities:
  - id: auth
    contract: { source: path, ref: capabilities/auth/contract, version: 1 }
    frontend: { source: git, url: https://github.com/acme/auth_frontend.git, ref: v1.2.0 }
    backend:  { source: hosted, package: auth_rest, version: 1.0.0 }
  - id: catalog
    contract: { source: path, ref: capabilities/catalog/contract, version: 1 }
    frontend: { source: path, ref: capabilities/catalog/frontend, version: 1 }
    backend:  { source: git, url: https://github.com/acme/catalog_rest.git, ref: v0.8.0 }
runtime: local-host          # in-process | local-host | remote
```

`modular link` resolves the graph, generates registries and local `path:` overrides for development, and writes `module.lock` with checksums. A package can be copied out of this template and developed alone with `dart test` or `flutter test`; composition consumes its published version or git ref later.

**Transport-agnostic backend host.** `runtime/modular_host` is a pure Dart host that can run any backend package:
- **in-process** during app tests (in-memory adapters),
- **local process** during development (`dart run tool/host.dart --capability auth`),
- **remote service** in production by pointing the contract's `Remote<Port>` adapter at a configured endpoint.

Frontend modules consume the same `AuthPort` in all three modes. Swapping local to remote changes `modular.yaml`, not widget code.

## 4. Architecture layers

```text
modular/
  AGENT-INDEX.md              # one line per capability, the agent's first read
  AGENT.md                    # short root contract: 4 commands, boundaries
  modular.yaml                # composition: capability sources and versions
  module.lock                 # resolved graph and checksums
  core/                       # tiny primitives only: Result, AppError, Capability, Port
    modular_core/
  capabilities/
    auth/  catalog/  cart/  settings/  notifications/
      capability.yaml  contract/  frontend/  backend/  AGENT.md  README.md
  shared/                     # cross-capability utilities, each own package
    logging/  config/  http_client/  secure_storage/
  shell/
    modular_shell/            # minimal Flutter host: boot, router host, registry bootstrap
    modular_host/             # pure Dart backend host: local process / remote adapter
    modular_cli/              # add, remove, link, doctor, graph, context, impact, verify
  generated/                  # CLI-owned, deterministic, no timestamps or host paths
    capability_registry.dart  # registered contracts, frontends, backend endpoints
    event_topics.dart         # typed event topic constants
    native_manifest.dart      # declared permissions and native setup
  docs/
    MODULAR-TEMPLATE-PLAN.md
    visualizations/modular-graph.html
```

### `capability.yaml` sketch

```yaml
schemaVersion: 1               # descriptor format version (independent of capability version)
id: auth
version: 1
parts: [contract, frontend, backend]
provides:
  ports: [AuthPort@1]
  events: [session.signed_in@1, session.signed_out@1]
consumes:
  ports: [HttpClientPort@1, SecureStorePort@1]
  events: []
configKeys: [AUTH_BASE_URL]
permissions: []
tests:
  contract: dart test capabilities/auth/contract
  frontend: flutter test capabilities/auth/frontend
  backend: dart test capabilities/auth/backend
agent:
  entryFiles: [capability.yaml, AGENT.md, contract/lib, frontend/lib, backend/lib]
  budgetLines: 1800              # proposed target, calibrated in P3
```

## 5. Agent efficiency: context ladder and impact scope

An agent should never need to read the whole template. Four levels, each returning structured JSON:

| Level | Command | Returns | Purpose |
|---|---|---|---|
| L0 Index | `modular graph --json` | capability IDs, parts, versions, port IDs | Choose where to look |
| L1 Capability | `modular context auth --json` | `capability.yaml`, `AGENT.md`, `contract/lib` public barrel, exact paths and byte counts | Understand the boundary |
| L2 Package | `modular context auth/frontend --json` | that package's files and its contract's public API only | Implement a slice |
| L3 Impact | `modular impact <file> --json` | dependent packages and the exact tests to run | Verify without full suite |

- `AGENT-INDEX.md` stays under one screen. Every capability `AGENT.md` stays under one page and lists bounded slices with a failing test first.
- No global grep of the template is needed to find ownership: every source file's owning capability is derivable from path and recorded in `module.lock`.
- **No token savings claim** until P3 runs real agent tasks with measured input tokens. Proposed line budgets in `capability.yaml` are targets, not results.

## 6. Plug, unplug, and scale rules

1. **Single selection file.** `modular.yaml` names active capabilities and parts; `modular link` regenerates `generated/` and local development overrides.
2. **Absence proof.** Removing a capability removes its contract registration, frontend routes, backend endpoint, event topics, config keys, permissions, dependencies, and generated code. A test asserts zero residue.
3. **No cross-capability imports.** Static check fails if a package imports another capability's package; only `core`, its own `contract`, and declared `shared` packages are allowed.
4. **Typed event topics.** Cross-capability reactions use versioned event topics from `generated/event_topics.dart`, not direct calls. Topic consumers are declared in `capability.yaml` and checked by the graph validator.
5. **Port version negotiation.** `AuthPort@1` consumers cannot bind to `AuthPort@2` without an explicit adapter; mismatches fail before writing.
6. **Scale property.** Central generated code grows with active capabilities, not with the total catalog. A new capability is a new directory plus one `modular.yaml` entry.

## 7. Verification pyramid

| Level | Scope | Gate |
|---|---|---|
| L0 | `core` primitives, `capability.yaml` and manifest schema | Schema/unit tests |
| L1 | Each package in isolation (`dart test`, `flutter test`) | Non-zero executed test count, 0 skips |
| L2 | Capability triad: contract + frontend + backend + fake transport | Isolated UI/backend contract tests |
| L3 | Composition: plug/unplug, absence, deterministic regeneration, dry-run parity | Generated-project absence and golden diff tests |
| L4 | Runtime host: in-process swap to local process to remote endpoint | Contract suite run against all three transports |
| L5 | Agent context ladder and impact scope on real tasks | Measured token/line report; no invented savings |

CI runs L0 to L3 on every change; L4 runs on host or transport changes; L5 is a release gate with published measurements.

## 8. Delivery phases

| Phase | Deliverable | Gate |
|---|---|---|
| P0 | `core` primitives, `capability.yaml` schema, `modular.yaml` validator | L0 |
| P1 | `shell` + `host` + `generated` registries + `modular link/add/remove/context/impact/doctor` | L0, L3 determinism and absence |
| P2 | First complete triad: `auth` (`contract`, `auth_ui`, `auth_rest`) + second triad `catalog` | L1, L2, L3 |
| P3 | Context ladder measurement on real agent tasks; calibrate line budgets | L5 measured report |
| P4 | Runtime host transports (in-process, local process, remote adapter) | L4 |
| P5 | Scale check: add third triad and remove one capability without editing existing ones | L1 to L3, zero-edit proof |
| P6 | Agent ergonomics and docs, then RC and stable release of `modular` | Exact-commit full gate; no changes to `v1.0.0` tags |

**Out of scope for P0-P2:** all 27 `v1.0.0` modules, provider SDK parity, iOS generation, and any claim of reduced token usage before P3 measurement.

## 9. Risks and mitigations

| Risk | Mitigation |
|---|---|
| Per-capability contracts fragment shared types | `core` holds only universal primitives; versioned port IDs prevent silent drift |
| Multiple repositories complicate local development | `modular link` writes path overrides automatically; `module.lock` pins exact versions |
| Event topics become an untyped global bus | Topics are versioned constants generated from `capability.yaml` with declared producers/consumers |
| Context ladder becomes another large doc | Every level has a hard file/line budget enforced in CI |
| Backend "run anywhere" overpromised | Pure Dart packages behind explicit `Remote<Port>` adapters; transport modes tested in L4 |

## 10. Relationship to the visualization

[`docs/visualizations/modular-graph.html`](visualizations/modular-graph.html) is a full node-link connection graph of the v2 model: 23 packages and 34 directed edges across composition, core/shared, capability contracts, frontends, backends, generated registries, and the two runtime hosts. Solid edges show port contracts and implementations, dashed edges show typed event topics, dotted edges show runtime and generated wiring. Clicking any node highlights its incident edges and lists exact port or event names; capability toggles plug or unplug whole triads and recompute visible packages and connections. The page also includes the context ladder and three runtime transport modes. All numbers are either measured from `v1.0.0` or labelled as proposed targets. It is a design communication artifact, not a shipped product surface.
