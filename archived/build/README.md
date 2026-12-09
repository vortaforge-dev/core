# `archived/build/`

These Gradle scripts were extracted from the root `build.gradle` on
2026-11-05. Although they are kept under `archived/`, several are currently
applied to the **live** `packs/` tree. The archive directory name does not mean
they are inactive build inputs. The extracted Gradle files retain their
original retirement-era headers; use the current-use column below and the root
`build.gradle` for present wiring. Keep those historical source snapshots
unchanged.

| File | Root build section | Current use |
|---|---|---|
| `origin-watermark-helpers.gradle` | 3 — provenance helpers and `checkOriginWatermarks` | Applied |
| `pack-packaging-helpers.gradle` | 3b — copy/zip helpers and path filters | Not applied; its relevant helpers are included in `origin-watermark-helpers.gradle` |
| `zip-packs.gradle` | 4 — `zipPacks` | Applied; creates one ZIP per `pack.mcmeta` directory under live `packs/` |
| `pack-validation-helpers.gradle` | 5 — `vc*` helpers | Applied |
| `check-packs.gradle` | 5 — `checkPacks`, `printPackList`, `printPackFormats` | Applied; `zipPacks` depends on `checkPacks` |
| `merge-datapacks.gradle` | 6 — `mergeDatapacks` | Applied as an explicit task; not part of the canonical `ci` package graph |

The datapack programme was re-enabled on 2026-11-30 for a bounded allowlist,
with Vortex added as a live root on 2026-12-07. `build.gradle` applies the
scripts marked “Applied” above to validate and package live allowlisted packs;
they do not build or modify the historical copies under `archived/packs/`.
The canonical `ci` task reaches `checkPacks` and `zipPacks` through
`packageProject`.

Treat changes to an applied file as live build-system changes and review them
accordingly. `archived/archive.json` keeps the historical project copies marked
`disarmed: true`; that flag does not disable the separately restored build
scripts or the active pack tree.
