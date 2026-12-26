> [!CAUTION]
> **Bu proje durdurulmuştur. Bakımı yapılmıyor, kullanmayın.**
> **This project is discontinued and unmaintained. Do not use it.**
> Kod ve iş akışları bilerek devre dışı bırakıldı. Eski sürümler ve release dosyaları bu durdurmayı içermez.
> Code and workflows are intentionally disabled. Older commits and release files do not include this stop.
>
> _AI ile yazıldı._

# vortaforge-dev/core

Monorepo for VortaForge: **Fabric mods and allowlisted Minecraft datapacks**.
Historical datapack sources remain frozen under `archived/`; active pack roots
and restored tooling are explicitly gated - see [Datapack support](#datapack-support).

Reusable GitHub Actions are available through the [root action](action.yml) and individually under [`actions/`](actions/README.md).

---
## Hosting note

This project is hosted on GitHub, a centralized platform that collects
account, payment, device and IP-derived location data (see the
[GitHub Privacy Statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement)).
In May 2026 GitHub confirmed a breach of its internal repositories through a
poisoned VS Code extension; it stated that customer repositories and user
data were not affected. Everything here is open source, so you are free to
clone it and host it on your own infrastructure.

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

## Datapack support

> [!IMPORTANT]
> Datapack support was re-enabled by the maintainer on 2026-11-30. The
> [`datapacks.disabled.json`](datapacks.disabled.json) switch is `"enabled": true`;
> only the 13 pack roots in its `allowlist` may live under `packs/`. Historical
> archive copies remain `"disarmed": true`. Restored tooling and pack roots
> sourced from another archived project are declared in `archived/archive.json`
> under `restored_paths`; roots returned to their former location use `original_path`.
>
> Re-enabling does not resolve the historical risks described below. The guard
> still rejects unallowlisted pack roots and any datapack embedded in a mod.
> CI validates the current diff from its pull-request or push base commit.
> Read [`docs/ARCHIVAL.md`](docs/ARCHIVAL.md) for active controls and
> [`archived/README.md`](archived/README.md) for the historical archive.

## What the switch actually does

`datapacks.disabled.json` is the authoritative programme switch. When enabled,
its `allowlist` and the archive registry constrain active pack roots and
restored tooling. Embedded datapacks in mods are refused regardless of switch
state.

Measured behaviour of `scripts/repo/datapack_guard.py`, for a new file
(`A`) at each path:

| Path | `enabled: true` | `enabled: false` | Rule |
| --- | --- | --- | --- |
| `packs/<allowlisted-root>/...` | allowed | **blocked** | switch allowlist + archive registry |
| `packs/<unlisted-root>/...` | **blocked** | **blocked** | `live-packs-tree` |
| registered restored tooling | allowed | **blocked** | switch + `restored_paths` |
| `mods/<mod>/.../data/ns/function/a.mcfunction` | **blocked** | **blocked** | `embedded-datapack` - unconditional |
| `mods/<mod>/.../pack.mcmeta` | **blocked** | **blocked** | `embedded-datapack` - unconditional |
| `archived/packs/.../*.mcfunction` | allowed | allowed | frozen historical snapshot |
| `examples/e/data/ns/function/a.mcfunction` | allowed | **blocked** | `new-datapack` - the switch |
| `anything/*.mcfunction` (outside all of the above) | allowed | **blocked** | `new-datapack` - the switch |

The switch does not authorize a new `packs/` root by itself: that requires both
an allowlist entry and a matching registry record. It never allows a mod jar to
embed a pack; `mods/macroengine` previously carried 1,525 data files plus a
`pack.mcmeta`, so `mods/` is guarded independently of switch state.

## Historical reason for the 2026 retirement

> [!WARNING]
> Datapacks were retired in 2026 because of the engineering and runtime risks
> described below. The maintainer later chose to re-enable a bounded set. Those
> risks remain; the allowlist is not a safety certification or endorsement of
> individual packs.

The retirement list below is why. It is written from the maintainer's own
experience shipping, reviewing and *playing with* these packs — not from a
generic "vanilla vs modded" debate.

### 1. No type safety, anywhere

> [!CAUTION]
> Everything that crosses a boundary in a datapack is an **untyped string**.
> A function argument, a `data storage` read, a scoreboard value, a macro
> expansion, an NBT path — none of them have a type, a schema, or a compiler.
> A typo in a selector or a storage key is discovered at runtime, by the
> player, in the world.

| What a mod gives you | What a datapack gives you |
|---|---|
| A compile step (`javac`), types, generics | Nothing between your file and the world |
| IDE completion from the real API | Completion only if a third-party schema is current |
| Deterministic refactors | `grep` and hope |
| Unit tests that fail the build | Manual play-testing in a world |

A datapack's "type system" is a JSON schema maintained by volunteers. When
Mojang changes a format, the schema lags, the tooling lags, and the failure
mode is a silent no-op: the function runs and does nothing, or throws one line
into a log nobody reads.

### 2. The security model is not a security model

> [!IMPORTANT]
> Datapack code is executed by the server at `function-permission-level`
> (default 2). A pack that stores a string and later feeds it to `function`
> turns any writable surface — a sign, a book, a name tag, an anvil rename, a
> chat message, another pack's storage — into a **command execution surface**.

This is not theoretical in this repository: `macroEngine` and `TunnelScript`
both existed to execute user-authored command strings, which is why their own
documentation carried warnings that the content is "third-party content, not
audited, verified or endorsed". Once a pack can execute a string, the trust
boundary is whatever the weakest installed pack writes into storage. There is:

- **no sandbox** — the pack runs with the server's own authority;
- **no capability list** — nothing distinguishes "needs to read a scoreboard"
  from "needs `op`-level commands";
- **no audit trail** — a command is executed and the log records nothing by
  default;
- **no signature** — a datapack is a ZIP of plain files with no provenance.

Mods are not magically safe either (Java is arbitrary code), but a mod at least
has a reviewable source tree, a build artifact, a hash, and a loader that names
what it touches. A datapack has none of that and *still* executes commands.

### 3. No debugging, no inspection, no warnings

- There is **no debugger**. The only feedback is `/function` plus watching the
  world change.
- Errors are **one line in `latest.log`**, usually swallowed; a failed function
  call does not stop the caller.
- There is **no stack trace** and no call-site information — macro-expanded
  functions are unattributable once the string is built.
- There is **no lint** in vanilla. A whole ecosystem of third-party linters and
  language servers had to exist to approximate what `javac` gives for free; two
  of the packs here depended on exactly that tooling to stay coherent.
- **No coverage, no assertions, no CI-observable behaviour.** Testing meant
  standing on a server and clicking things.

> [!TIP]
> If you are looking for a rule of thumb: **anything you cannot write a failing
> test for before fixing is not engineering, it is a rehearsal.** That is the
> a major reason for the original retirement; re-enabling does not remove that
> limitation.

### 4. Low score on every axis that mattered

| Axis | Datapacks | Fabric mods |
|---|---|---|
| Type safety | none | Java |
| Security model | server authority, string execution | reviewed source + loader |
| Debugging | none | debugger, stack traces |
| Warnings / lint | third-party, version-lagged | compiler |
| Testing | manual, in-game | JUnit, CI |
| Client-side features | impossible | first class |
| Performance ceiling | command interpreter, per tick | native code |
| Upgrade cost | formats change every major version | mapped APIs |

### 5. The maintainer's own experience as a player

> [!NOTE]
> The decisive argument was not architectural. It was that using these datapacks
> **without a client mod installed** — the entire selling point of datapacks —
> still produced real problems: silent breakage, behaviour that depended on
> another pack in the same world, and no way to tell what had gone wrong. If the
> unique advantage of the platform does not survive contact with a normal
> player, the platform is not worth the cost.

The same class of problems kept arriving in pull requests. The current guard
limits live pack roots to an explicit allowlist, while continuing to reject
datapacks embedded in mod jars.

### What this means for contributors

> [!TIP]
> Bring a **Fabric mod**, not a datapack. `mods/` is where features live, the
> Gradle graph builds it, the tests run in CI, and the release pipeline ships
> the jar. See [`CONTRIBUTING.md`](CONTRIBUTING.md).

- Existing allowlisted roots under `packs/` and explicitly registered restored
  tools may be changed; a new root requires both switch and registry updates.
- A datapack embedded in `mods/` is always refused. Historical archive copies
  stay frozen and disarmed; a live counterpart must be explicitly registered.
- Accounts on the [blocklist](blocklist/blocklist.json) are refused unless a
  maintainer adds the `datapack-approved` label — and that label does not
  override the account block itself.

## Structure

- `mods/`        — Fabric mods (Gradle subprojects, auto-discovered by `settings.gradle`)
- `packs/`       — 13 allowlisted live roots; `vortex/` contains four nested pack/resource-pack directories that are checked and packaged separately.
- `archived/`    — Historical project copies, frozen and disarmed. Registry: `archived/archive.json` (schema v2); validate with `scripts/repo/check_archive.py`.
- `blocklist/`   — Account blocklist (`blocklist.json`) enforced by the guard and mirrored org-wide by `vortaforge-dev/.github`.
- `scripts/`     — Maintainer tooling, grouped by what it owns:
  - `scripts/repo/` — repository policy checks: the guard, the kill switch, the archive validator and the watermark checker.
  - `scripts/git/`  — versioned `pre-commit` / `pre-push` hooks (`git config core.hooksPath scripts/git/hooks`).
  - `scripts/ops/`  — operational helpers that a workflow calls, e.g. `backup-org.sh` (run by `backup-org.yml`).
  - `scripts/site/` — the Python data-snapshot builder for the landing page.
  - `scripts/tests/`— offline regression tests for everything above.
- `docs/`        — Maintainer notes: [`docs/ARCHIVAL.md`](docs/ARCHIVAL.md) explains the retirement, [`docs/MAINTAINER_GUIDE.md`](docs/MAINTAINER_GUIDE.md) the rules, and [`docs/SCORECARD.md`](docs/SCORECARD.md) scores every part of the repository.
- `examples/`    — Example Fabric mods and registered datapack templates
- `build-logic/` — Shared Gradle script (`shared-fabric-mod.gradle`) applied by the mod subprojects
- `datapacks.disabled.json` — The programme switch (currently `"enabled": true`; see [What the switch actually does](#what-the-switch-actually-does))

Content that does not fit another category is not given its own directory.
Register it in `archived/archive.json` with `"kind": "other"` instead; the
schema (`archived/archive.schema.json`) enumerates the valid kinds.

---

## Building

> **⚠️ Warning: Ward starts a Minecraft server only in its isolated GitHub-hosted CI job.** The active workflow is `.github/workflows/ward.yml`; the harness must remain isolated, whitelisted, verified and cleaned up. Never run `scripts/ward_ci.sh` on a developer machine, production host or real world.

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
# Guard (allowlist, no datapacks embedded in mods), switch, archive registry,
# repository regression tests. Ward is a separate isolated GitHub workflow.
./gradlew verifyProject

# Builds the Fabric modules and writes the project inventory.
./gradlew packageProject -PconfirmZip=yes

# The canonical local CI graph: verifyProject + packageProject.
./gradlew ci -PconfirmZip=yes

# Datapack-specific checks:
./gradlew checkDatapackSwitch     # is switch state and marker coherent?
./gradlew checkArchive            # do live paths match switch and archive registry?
./gradlew checkPacks
./gradlew zipPacks -PconfirmZip=yes
./gradlew printArchiveList        # what is archived, and why
python3 scripts/repo/datapacks_disable.py status
python3 scripts/repo/datapack_guard.py --staged --protect --blocklist
```

The restored `checkPacks`, `zipPacks`, `mergeDatapacks` and provenance tasks are
implemented in [`archived/build/`](archived/build/) and applied by the root
build. The historical copies remain disarmed; the live tasks validate and
package only the current `packs/` tree.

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
that runs the canonical `./gradlew ci -PconfirmZip=yes` graph with the PR/push
base supplied to the archive guard. The optional guigenmc packaging job safely
skips when its archived source is absent. Every job behind the reusable workflow's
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

`verifyProject` runs the datapack guard, the switch, archive validation,
allowlisted pack checks, focused repository safeguards and the Python/Node
regression suites. `packageProject` builds the Fabric mods, creates allowlisted
pack ZIPs and writes the project inventory. The old repository and GitHub audit
scripts were removed; retained checks and coverage gaps are listed in
[scripts/README.md](scripts/README.md).

Historical Spyglass/JSON and release-builder sources remain archived. Restored
lint tooling is explicitly registered; the Ward server harness runs only in
isolated GitHub-hosted CI.

The separate `mods/rtwrapper-mod` and `mods/datapack-fixer` sources were
removed in the 2026-10-30 cleanup. The historical
`packs/RTWrapper/rtwrapper-fabric` source remains excluded from the Gradle
build; no RTWrapper Fabric mod is built as a replacement.

### Release ZIPs for the packs

The Gradle `zipPacks` task produces ZIPs for the allowlisted roots after
validation and provenance checks. The historical standalone
`scripts/build_release.py` remains archived at
`archived/tools/build-release/build_release.py`; its `dynamic-surfaces.json`
inventory and `docs/dynamic-command-gate.md` contract are historical references.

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
by **Runtoolkit**. It is maintained here as `vortaforge-dev/core`; the original
copyright notices in each `LICENSE`/`NOTICE` file are preserved.

