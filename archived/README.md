# archived/

> [!CAUTION]
> **Historical snapshots are frozen.** The preserved Gradle scripts under
> `archived/build/` are applied to the live `packs/` tree; the archived project
> copies themselves remain disarmed. A restored live counterpart must be
> declared by the switch and registry.

Historical project copies here are **frozen and hard-disarmed**. `settings.gradle`
does not scan this directory. The active build applies selected source scripts
from `archived/build/`; those scripts validate and package the live `packs/`
tree, not the historical copies.

**Status: datapack support was re-enabled on 2026-11-30.** The switch in
`datapacks.disabled.json` is enabled and allowlists the 13 active pack roots.
Each historical archive entry remains `"disarmed": true`; its live counterpart
is tracked by `original_path` or `restored_paths`. The live `packs/vortex` root
maps to the frozen `vortex-source` record; the archive copy itself remains
inert. The guard rejects unlisted pack roots and datapacks embedded in mods.

## Why

Datapacks, as shipped here, had:

* **no type safety** — every value that crosses a function call, a storage
  read, a scoreboard comparison or a macro expansion is an untyped string that
  nothing checks at load time or at run time;
* **no security model** — stored-string command execution runs at
  `function-permission-level` with no authentication boundary, and each pack
  needed its own opt-in gate (`docs/dynamic-command-gate.md`, archived) that a
  player could not verify;
* **no debugging** — no trace, breakpoint, log or state inspection beyond
  hand-written `tellraw`;
* **no warnings** — malformed references and wrong pack formats failed silently
  or at run time instead of at build time;
* and it **scored low in review**.

It was bad enough that it would have been better had it not shipped at all. The
maintainer gave up on it after hitting real problems as a plain player using
a datapack **with no client mod installed**, and the same class of problems
kept showing up in pull requests.

## Layout

| Path | Contents | Registry ids |
|---|---|---|
| `archived/packs/` | Historical snapshots for 12 pack roots (11 datapacks + 1 resource pack). Byte-identical duplicates are retained at their live `original_path`; registry entries and pointer files preserve the mapping. | `dailybonus` … `vf-macro` |
| `archived/tools/` | Historical datapack generators, linters and test harnesses. Some have explicitly registered live counterparts; the archived copies remain inert. | `dpgen`, `gui-generator`, `datapack-lint`, `build-release`, `ward`, `datapack-blocker-mod`, `fix-text-components`, `remove-handover` |
| `archived/build/` | Preserved datapack Gradle logic, extracted **verbatim, as separate files**. Selected scripts are applied to the live pack tree. | `build-*` |
| `archived/examples/` | `template-datapack/` — the example pack template. | `template-datapack` |
| `archived/docs/` | `dynamic-command-gate.md`, `static-analysis-findings-2026-10-30.md`. | `dynamic-command-gate-doc`, `static-analysis-findings` |
| `archived/merge-manifest.json` | The merge manifest that used to drive `mergeDatapacks`. Kept next to the packs it merged. | — |
| `archived/archive.json` | The registry (schema: `archive.schema.json`, `schema_version` 2). | — |
| `archived/datapacks.disabled` | Human-readable marker for the kill switch. | — |

### `archived/build/` — the extracted Gradle logic

| File | Was `build.gradle` section |
|---|---|
| `origin-watermark-helpers.gradle` | 3 — `findOriginWatermarks`, `findPackDirs`, `findMissingWatermarks`, `showOriginWatermarks`, `cleanOriginWatermarks`, `checkOriginWatermarks` |
| `pack-packaging-helpers.gradle` | 3b — `copyDirRecursive`, `zipDirectory`, sensitive/generated/Ward path filters |
| `zip-packs.gradle` | 4 — `zipPacks` |
| `pack-validation-helpers.gradle` | 5 — `vc*` helpers (namespace, pack format, function reference resolution) |
| `check-packs.gradle` | 5 — `checkPacks`, `printPackList`, `printPackFormats` |
| `merge-datapacks.gradle` | 6 — `mergeDatapacks` |

These were split out on 2026-11-05. The root `build.gradle` applies the
validation and packaging scripts to live, allowlisted pack roots. The files are
the exact record of the original implementation, and
`scripts/tests/test_repo_invariants.py` asserts the important parts (watermark
guards, Ward-test exclusions, dry-run safety) against these files.

## Validation

```bash
python3 scripts/repo/check_archive.py            # authoritative registry check
./gradlew checkArchive                      # same, through Gradle
./gradlew checkDatapackSwitch               # kill switch engaged?
python3 scripts/repo/datapacks_disable.py verify # switch + marker + allowlist + registry
./gradlew printArchiveList                  # human-readable list
```

`check_archive.py` fails when:

* the schema version is not 2, a required field is missing, an unknown field is
  present, an enum/date/id is invalid, or `reason` is missing;
* an entry is not `"disarmed": true` (a missing `disarmed` is an error, so a v1
  registry cannot silently re-enable code);
* a `kind: "datapack"` entry does not set `"is_datapack": true`;
* `path` escapes the repository, does not exist, or does not start with
  `archived/`;
* a `.github/` path or a workflow file would live under `archived/`;
* an `original_path` exists without an enabled switch, pack allowlist or
  matching `restored_paths` declaration;
* a directory under `archived/packs/` or `archived/tools/` has no registry
  entry, or a registry path has no directory (bijection);
* the active `packs/` roots differ from the switch allowlist/registry, or live
  restored tools are not listed in `restored_paths`;
* `settings.gradle` scans `archived/`.

`-PcheckArchiveStrict=true` / `--strict` turns warnings (e.g. a missing
successor) into failures.

## The kill switch

| Piece | Path | Meaning |
|---|---|---|
| Switch | `datapacks.disabled.json` | Currently `"enabled": true`; its allowlist governs pack roots under `packs/`. Missing or unreadable counts as disabled. |
| Marker | `archived/datapacks.disabled` | Human-readable explanation. |
| Token | `datapacks.disabled.json#reenable_token` | Required to re-enable. |
| CLI | `scripts/repo/datapacks_disable.py` | `status`, `disable`, `enable`, `verify`. |
| Guard | `scripts/repo/datapack_guard.py` | Allows registered allowlisted roots and restored paths; always blocks datapacks embedded in `mods/**`. |

If an intentional disable is needed, use the token recorded in the switch:

```bash
python3 scripts/repo/datapacks_disable.py enable \
    --token VORTAFORGE-DATAPACKS-2026-11-05-DISARMED \
    --reason "why this is being re-enabled, in one sentence"
```

The command only flips the switch; it does not move or delete files. While
disabled, verification fails until live pack roots and restored tooling are
removed or moved back into the archive. Re-enabling requires a recorded reason,
an explicit allowlist entry for each live pack root, a matching archive record,
and `restored_paths` declarations for any live tools. Historical copies stay
disarmed in either state.

## Rules

- **Keep historical snapshots intact.** A restored live counterpart is separate
  from the archived copy and must be declared in `restored_paths`; pack roots
  also require an allowlist entry and matching `original_path`.
- **No new content.** A PR that adds or edits anything under `archived/` is
  expected to change `archive.json` in the same commit; CI reviews the diff
  against the registry.
- **Archived project copies remain disarmed.** Selected `archived/build/*.gradle`
  scripts are intentionally applied to live pack roots; build tasks must not
  read archived pack or tool copies as build inputs.
- **Licences and provenance stay intact**: each project's `LICENSE`, the
  `_vc_origin.mcfunction` watermarks, `NOTICE.md` and `THIRD_PARTY_LICENSES.md`
  remain either in the archive or in its verified live copy.
- **A workflow must never live under `archived/`.** The active Ward workflow
  belongs under `.github/workflows/ward.yml` and is registered as a restored
  path; `check_archive.py` enforces that distinction.

## ⚠️ Warning — Ward is isolated CI only

The Ward harness starts a Minecraft server only in the isolated GitHub-hosted
workflow. Preserve its network isolation, whitelist, verification and cleanup.
**Never run `scripts/ward_ci.sh` on a developer machine, production host or next
to a real world.**
