# vortaforge/core

Monorepo for VortaForge: **Fabric mods** and, since 2026-11-29, the live datapacks in
[`packs/`](packs/README.md). Retired datapack projects remain frozen under
[`archived/`](archived/README.md) - see [Datapacks](#datapacks-restored-2026-11-29).

Reusable GitHub Actions are available through the [root action](action.yml) and individually under [`actions/`](actions/README.md).

---
# 🚨 CRITICAL SECURITY RISK

> [!CAUTION]
> **CRITICAL SECURITY & PRIVACY ISSUE**
>
> BTK Decision No. 2023/DK-İD/119 introduces serious structural risks:
>
> - **Privacy:** Potential exposure of sensitive user data (Articles 12–13).
> - **Infrastructure:** Broad technical information disclosure requirements (Article 18).
> - **Availability:** Up to 90% network bandwidth throttling (Articles 22, 29, 32).
> - **Data security:** Increased data concentration risks (Article 13).
> - **Content integrity:** Potential over-removal of legitimate content (Article 36).
>
> **Impact:** Potential systemic consequences for users, developers, businesses, and digital infrastructure.
>
> **Classification: CRITICAL**
>
> *This assessment identifies structural risks, not confirmed security breaches or exploitable vulnerabilities.*
---

<!--
This opening line is the repository's GitHub description verbatim. Change one,
change the other:
  curl -X PATCH -H "Authorization: Bearer $TOKEN" \
    https://api.github.com/repos/vortaforge-dev/core \
    -d '{"description": "<the new line>"}'
They had already drifted apart once ("Consolidated monorepo for the
vortacraftmc ecosystem."), which is circular - the organization *is*
the project name, so the description said nothing about what is in here.
-->

## Datapacks (restored 2026-11-29)

Datapacks are back in this repository. The programme switch
[`datapacks.disabled.json`](datapacks.disabled.json) reads `"enabled": true`, and
the live datapacks sit under [`packs/`](packs/README.md):

| Pack | Path | Source |
|---|---|---|
| Vortex library pack (`vortex-dp`) | `packs/vortex/vortex-dp/` | [`vortaforge/vortex`](https://github.com/vortaforge-dev/vortex) (full repo copy, `.git` and nested CI removed) |
| Vortex example | `packs/vortex/examples/vortex-example/` | same |
| VF Macro Backport | `packs/vf-macro-backport/` | [`vortaforge/vf-macro-backport`](https://github.com/vortaforge-dev/vf-macro-backport) |

What changed in this restore:

- **EOL lifecycle code removed.** The `vf_eol_*` lifecycle namespaces, the
  `execute ... vf_eol_*:lifecycle` guards and the `# EOL entry guard` comments are
  gone from every datapack in the repository. The Fabric-side check
  (`components/macroengine-modules/tools/check_no_eol.py`) still refuses EOL content in
  mod output.
- **Duplicate archived copies removed** (`archived/imported/vortex`,
  `archived/tools/vortex-source`, `archived/tools/vortex-support`,
  `archived/examples/vortex-example`, `archived/packs/vf_macro`). The canonical copies
  are the ones under `packs/`; history is in git.
- **Datapack-specific Gradle tasks removed** (`guardArchives`, `checkDatapackSwitch`).
  The guard runs as Python in `pre-commit` and `pre-push`; the CI job
  `datapack-guard` (disabled in CI since 2026-11-29, `if: ${{ false }}` in `quality.yml`). `scripts/repo/datapacks_disable.py verify` checks the switch.
- **`vortex-dp-1.21.8` removed.** It targeted 1.21.7–1.21.8 with the older predicate and
  time syntax; its fixes that apply to 26.x were carried into `vortex-dp`.

### What is still refused

The guard (`scripts/repo/datapack_guard.py`) keeps these rules even with the switch on:

- **Embedded datapacks in mods.** `mods/` must never carry a `data/` tree or a
  `pack.mcmeta` (`embedded-datapack`). This is independent of the switch.
- **EOL content anywhere.** `vf_eol_*` namespaces and `# EOL entry guard` lines are not
  accepted in datapacks or in Fabric output.
- **Blocklisted accounts** (`blocklist/blocklist.json`, mirrored by `vortaforge/.github`).
- **Registry drift.** Every archived project must stay registered and disarmed in
  `archived/archive.json` (`check_archive`).
- **Archived content is frozen.** New or edited files under `archived/` are not part of
  the live programme.

With the switch off, `packs/` must be empty and new datapack content is refused
(`live-packs-tree`, `new-datapack`).

### Earlier decision (2026-11-05)

The datapack programme was archived on 2026-11-05 and the packs moved to `archived/`. The
reasons recorded at that time (no type safety, no security model, no debugging, no
warnings, and problems for players without a client mod) are kept in
[`docs/ARCHIVAL.md`](docs/ARCHIVAL.md). The 2026-11-29 restore is a maintainer decision
that overrides the retirement and is recorded in `datapacks.disabled.json`.

## Structure

- `mods/`        — Fabric mods (Gradle subprojects, auto-discovered by `settings.gradle`)
- `packs/`       — Live datapacks (`vortex`, `vf-macro-backport`) while the programme switch is enabled; must stay empty while it is disabled. See [`packs/README.md`](packs/README.md).
- `archived/`    — Every retired project, frozen and disarmed: `archived/packs/`, `archived/tools/` (includes the archived `guigenmc` GUI-datapack generator), `archived/build/` (the datapack Gradle logic extracted from the root `build.gradle`), `archived/docs/`, `archived/examples/`. Registry: `archived/archive.json` (schema v2), validate with `scripts/repo/check_archive.py`.
- `blocklist/`   — Account blocklist (`blocklist.json`) enforced by the guard and mirrored org-wide by `vortaforge/.github`.
- `scripts/`     — Maintainer tooling, grouped by what it owns:
  - `scripts/repo/` — repository policy checks: the guard, the kill switch, the archive validator and the watermark checker.
  - `scripts/git/`  — versioned `pre-commit` / `pre-push` hooks (`git config core.hooksPath scripts/git/hooks`).
  - `scripts/ops/`  — operational helpers that a workflow calls, e.g. `backup-org.sh` (run by `backup-org.yml`).
  - `scripts/site/` — the PHP data-snapshot builder for the landing page.
  - `scripts/tests/`— offline regression tests for everything above.
- `docs/`        — Maintainer notes: [`docs/ARCHIVAL.md`](docs/ARCHIVAL.md) explains the retirement, [`docs/MAINTAINER_GUIDE.md`](docs/MAINTAINER_GUIDE.md) the rules, and [`docs/SCORECARD.md`](docs/SCORECARD.md) scores every part of the repository.
- `examples/`    — Example Fabric mods
- `build-logic/` — Shared Gradle script (`shared-fabric-mod.gradle`) applied by the mod subprojects
- `datapacks.disabled.json` — The programme switch (currently `"enabled": true`)

Content that does not fit another category is not given its own directory.
Register it in `archived/archive.json` with `"kind": "other"` instead; the
schema (`archived/archive.schema.json`) enumerates the valid kinds.

---

## Building

> **⚠️ Warning - a Minecraft server used to be started in exactly one place, and that place is archived.** The Ward (mcward) datapack test harness - `archived/tools/ward/ward_ci.sh`, `ward_guard.py` and its `ward.yml` workflow - was archived on 2026-11-05. The workflow is no longer under `.github/workflows/`, so GitHub does not run it, and nothing in the live repository starts, connects to or tests against a Minecraft server any more. Never run `ward_ci.sh` on a developer machine, a production host or next to a real world.

This repo uses Gradle to build all Fabric mod subprojects.

### Requirements

- JDK 25
- Node.js 20 (only for the offline website behaviour test) and Python 3 with pytest
- Gradle Wrapper (included, no separate Gradle install needed)
- Network access for initial dependency downloads

### Project lifecycle tasks

The root build exposes project-specific entry points in addition to the
per-module Gradle tasks:

```bash
# Guard (no new datapacks, no blocklisted accounts), kill switch, archive
# registry, repository regression tests. No Minecraft server is started.
./gradlew verifyProject

# Builds the Fabric modules and writes the project inventory.
./gradlew packageProject

# The canonical local CI graph: verifyProject + packageProject.
./gradlew ci

# Read-only checks:
./gradlew checkArchive            # is archived/archive.json valid and disarmed?
./gradlew checkOriginWatermarks   # do all datapacks carry an unaltered _vc_origin watermark?
./gradlew printArchiveList        # what is archived, and why
python3 scripts/repo/datapacks_disable.py status
python3 scripts/repo/datapacks_disable.py verify
python3 scripts/repo/origin_watermarks.py --check
python3 scripts/repo/datapack_guard.py --staged --protect --blocklist
```

The datapack tasks (`zipPacks`, `mergeDatapacks`, `checkPacks`,
`lintDatapacks`, `checkProvenance`, `installDatapackLintDependencies`,
`testDpgen`, ...) **no longer exist**. Their implementation is archived verbatim
in [`archived/build/`](archived/build/) and [`archived/tools/`](archived/tools/).

`buildAll` and `lint` remain available as focused compatibility tasks: the
first builds every Gradle subproject, and the second runs configured Checkstyle
tasks. `writeProjectInventory` writes a deterministic build report at
`build/reports/repository/project-inventory.json`.

### Build a single subproject

```bash
./gradlew :mods:<subproject-name>:build
```

### CI

When enabled in GitHub, pushes, pull requests and manual dispatches can trigger
`build.yml`, named **CI**. The workflow was manually disabled at the
2026-10-29 status check; historical successful runs do not prove new runs are
occurring. Its read-only `quality` job calls `quality.yml`, the reusable workflow
that runs the canonical `./gradlew ci -PconfirmZip=yes` graph on Python 3.12.
The separate guigenmc build job was removed on 2026-11-05 with the package it
packaged. Every job behind the reusable workflow's
explicit quality gate must pass before its `verified` output is true; whether
GitHub *requires* that gate for a merge is a repository-ruleset setting, not
something this file can prove.

The `publish` job is **paused in the workflow file** pending a reviewed,
append-only design and recovery plan. Its disabled implementation has
`contents: write`, runs in the `release` environment and consumes the
release-candidate artifact rather than checking out repository code. An
environment name alone is not an approval: manual approval happens only if
required reviewers are configured for `release` in GitHub settings.

Workflow *enablement* is also a GitHub setting and is not stored in git. At the
2026-10-29 status check, CI, CodeQL, Reusable Quality, Organization Backup,
CODEOWNERS Sync and Ward were manually disabled. Check the current GitHub
settings and actual run records before claiming coverage. This change retires
the separate AI Agent workflow and implementation; previous green runs or AI
comments are not independent human reviews. See the
[maintainer guide](docs/MAINTAINER_GUIDE.md) for preserved project rules.

`verifyProject` runs the kill switch, the archive registry validation, the
provenance watermark check, focused repository safeguards, and the Python/Node
regression suites. The `datapack-guard` CI job (disabled in CI since 2026-11-29, `if: ${{ false }}` in `quality.yml`). `packageProject` builds the Fabric mods and writes the project
inventory. The old repository and GitHub audit scripts were removed; the
retained checks and important coverage gaps are listed in
[scripts/README.md](scripts/README.md).

Spyglass/JSON lint, the Ward runtime tests and the deterministic pack release
builder are **archived** with the packs they served; they are not run by any
build or workflow any more.

The separate `mods/rtwrapper-mod` and `mods/datapack-fixer` sources were
removed in the 2026-10-30 cleanup. The historical
`packs/RTWrapper/rtwrapper-fabric` source remains excluded from the Gradle
build; no RTWrapper Fabric mod is built as a replacement.

### Release ZIPs for the packs

Retired. `scripts/build_release.py` is archived as
`archived/tools/build-release/build_release.py`; its `dynamic-surfaces.json`
inventory and the `docs/dynamic-command-gate.md` contract it referenced are
archived under `archived/tools/build-release/` and `archived/docs/`.

## History

This monorepo consolidates projects that were previously scattered across
individual repositories under the `runtoolkit` GitHub organization
(TunnelScript, LeftClickDetection, dp-depman, RTWrapper, datapack-fixer, template-datapack, InteractionClickDetection,
cmdTunnel-datapack, dpgen, TEMPLATE-MOD, macroEngine, guigen). That
organization has since been retired; its projects moved to `vortacraftmc` and then to `vortaforge`. The old repos
are archived with a pointer to this monorepo, and are not otherwise
maintained.

> **Correction (2026-10-08).** Earlier revisions of this list also named
> `inv_gui`, and a later paragraph warned against using it because its
> licensing as a [rarula/Sketch](https://github.com/rarula/Sketch) fork had
> never been cleared. **No `inv_gui` pack has ever existed in this
> repository** - `git log --all --diff-filter=A -- '*inv_gui*'` returns
> nothing, and no directory, `pack.mcmeta` or namespace by that name is
> present. The warning was about a project that was discussed but never
> merged in, so both the list entry and the paragraph have been removed
> rather than kept as a caveat about absent code.

**Original source:** this project originated as [`runtoolkit/suite`](https://github.com/runtoolkit/suite)
by **Runtoolkit**. It is maintained here as `vortaforge/core`; the original
copyright notices in each `LICENSE`/`NOTICE` file are preserved.

