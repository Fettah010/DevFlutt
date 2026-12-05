# Module authoring

This guide is for contributors adding or changing a generated-project module. A module is a
versioned manifest plus the template files it contributes, tests, and user documentation.
The manifest is the generator's source of truth for composition and output ownership.

## 1. Define the module contract

1. Read [`manifests/schema/module.schema.json`](../manifests/schema/module.schema.json) and a
   nearby module manifest. Keep the ID lowercase and stable; generated projects persist their
   selected module IDs in `.devflutt.yaml`.
2. Add a YAML file under `manifests/modules/`. Declare the module's `requires` and
   `conflictsWith`, supported `platforms`, dependencies, `nativeChanges`, permissions,
   configuration keys, privacy flags, generated `outputs`, setup instructions, and test coverage.
3. Add a preset only when the roadmap calls for it. Presets list explicit module IDs; they do not
   hide dependency or provider selection.
4. Keep platform limitations explicit. Android-only modules must reject iOS selections before
   generation; do not advertise a platform until its generated project is built and tested there.

Manifests require `id`, `version`, `category`, `summary`, `requires`, `conflictsWith`, `platforms`,
`pubDependencies`, `nativeChanges`, `permissions`, `configKeys`, `privacy`, `outputs`,
`requiredSetup`, and `tests`. Dependency entries are either hosted packages with a version
constraint or Flutter SDK packages with an SDK name.

## 2. Add generated files

Place templates in `bricks/project/__brick__/`. Conditional paths and file contents use Mason
variables from the brick configuration. Follow the matching patterns in
[`docs/ARCHITECTURE.md`](ARCHITECTURE.md) and the nearest existing module. Keep registrations,
routes, imports, dependencies, and native changes conditional on the selected module so an
unselected module leaves no residue in output.

List every contributed output in the manifest. Add a human-readable guide under `docs/modules/`
covering setup, behavior, privacy, platform limits, and how to run its tests. Update
[`docs/MODULES.md`](MODULES.md) when adding a user-selectable module or changing its contract.

## 3. Add regression coverage

- Add manifest and planner tests for requirements, conflicts, unsupported platforms, and invalid
  selections. Check that rejected input does not create an output directory.
- Add generated-project tests for the module's behavior and absence rules. Use fakes for remote
  services; do not require secrets for routine CI.
- If the module contributes Android permissions or components, audit the merged **release**
  manifest and assert both presence when selected and absence when omitted.
- Add the smallest risk-representative generated matrix case. Keep the matrix test-count and
  generated test-event guards enabled.
- For database or generated source changes, include migration/upgrade coverage and document the
  regeneration command.

## 4. Validate before opening a change

From the repository root:

```bash
dart pub get
dart run tool/ftemplate_cli/bin/ftemplate.dart validate --manifest manifests/modules/my-module.yaml
cd tool/ftemplate_cli
dart test
dart analyze --fatal-infos
cd ../..
```

Then generate the smallest app that includes the module and run the commands in
[`docs/TESTING.md`](TESTING.md): dependency resolution, formatting, analysis, tests, and
flavor-aware Android builds where applicable. Also generate a project without the module and
verify its dependencies, files, registrations, and permissions are absent. Record actual command
results; a valid manifest alone does not prove generated output works.

## 5. Keep changes compatible

Do not silently repurpose a released module ID, public CLI flag, or manifest field. Follow the
execution protocol's contract-change and roadmap rules, add an ADR when a decision changes
architecture, and update compatibility, upgrade, and security documentation when their claims
change.
