# Datapack retirement, kill switch and guard - `docs/ARCHIVAL.md`

> [!IMPORTANT]
> **This system is fail-closed.** A malformed blocklist, a missing git ref or an unreadable artefact is never treated as a pass - it is an error. A red gate is proof that the rule works.

> [!NOTE]
> **Patches:** `archived/patches/` (core) and `archived/patches-gh/`
> (`vortaforge-dev/.github`). Validated with 31 registry entries, 90 Python tests
> and Gradle 9.8.2. Installation steps: [`INSTALL.md`](../INSTALL.md).

This document describes the 2026-11-05 retirement and the bounded reactivation
on 2026-11-30: historical copies, active allowlist, guard behavior and CI
validation. The original retirement rationale is in
[`README.md`](../README.md#historical-reason-for-the-2026-retirement).

| Piece | Where | What it does |
|---|---|---|
| Programme switch | `datapacks.disabled.json`, `archived/datapacks.disabled` | Currently enabled. Its allowlist controls live `packs/` roots; missing/unreadable counts as disabled. |
| Switch CLI | `scripts/repo/datapacks_disable.py` | `status`, `disable`, `enable`, `verify` |
| Guard | `scripts/repo/datapack_guard.py` | permits allowlisted, registry-mapped pack roots and restored paths; always blocks packs embedded in `mods/**` and enforces the account blocklist |
| Archive registry | `archived/archive.json` (schema v2), `archived/archive.schema.json` | historical copies remain `"disarmed": true`; live pack roots map via `original_path` or `restored_paths`, while restored tools use `restored_paths` |
| Registry validator | `scripts/repo/check_archive.py` | fail-closed validation incl. disarmed/bijection/no-workflow rules |
| Account blocklist | `blocklist/blocklist.json` | logins, bot/AI rules, public-profile scan policy |
| Hooks | `scripts/git/hooks/pre-commit`, `scripts/git/hooks/pre-push` | run the guard before a commit/push |
| CI | `.github/workflows/quality.yml`, `verify` job | passes the PR/push base SHA into Gradle `guardArchives`; the canonical graph checks registry, switch and tests |
| Org-wide mirror | `vortaforge-dev/.github` | `blocklist/`, `scripts/blocklist_sync.py`, `workflows/datapack-blocklist-sync.yml` |
| Preserved Gradle sources | `archived/build/*.gradle` | selected scripts are applied to validate/package the live allowlisted packs |
---

## How do I install it?

### 1. Apply the patch series (recommended)

Every change is a `git format-patch` mailbox under `archived/patches/` (see its
own `README.md` for the order):

```bash
git clone https://github.com/vortaforge-dev/core.git
cd core
git checkout -b datapacks-retired        # never apply straight to main
git am archived/patches/*.patch          # preserves commit messages

# or, to try a single patch first:
git apply --stat  archived/patches/0001-*.patch
git apply --check archived/patches/0001-*.patch
git apply         archived/patches/0001-*.patch
```

`git am` recreates the commits (new hashes); it does not rewrite `main`.

### 2. `vortaforge-dev/.github` (organisation-wide)

```bash
git clone https://github.com/vortaforge-dev/.github.git && cd .github
git checkout -b datapack-blocklist
git am /path/to/core/archived/patches-gh/*.patch
```

`blocklist/blocklist.json` in `.github` is **derived** from `core`'s copy by
`scripts/blocklist_sync.py` and kept current by
`workflows/datapack-blocklist-sync.yml`. Edit `core`'s file and let the sync
run; do not hand-edit the generated one.

### 3. Install the hooks (pre-push blocking)

```bash
git config core.hooksPath scripts/git/hooks
python3 scripts/repo/datapack_guard.py --staged --protect --blocklist   # try it
```

`pre-commit` runs on every commit, `pre-push` on every push. `--no-verify`
bypasses them, which is why the same guard runs through Gradle in CI with the
actual pull-request or push base.

### 4. Verify

```bash
python3 scripts/repo/datapacks_disable.py status
python3 scripts/repo/datapacks_disable.py verify
python3 scripts/repo/check_archive.py --strict
python3 scripts/repo/origin_watermarks.py --check
./gradlew checkDatapackSwitch checkArchive verifyProject
python3 -m unittest discover -s scripts/tests -v
node scripts/tests/site_behavior.test.mjs
```

Expected: `verify` 0 problems, registry entries consistent, switch value as
set, Python tests pass and website behavior test passes.

### 5. Day-to-day use

```bash
python3 scripts/repo/datapacks_disable.py status                       # current state and reason
./gradlew printArchiveList                                        # what was archived, and why
python3 scripts/repo/datapack_guard.py --staged --protect --blocklist  # manual check
python3 scripts/repo/datapack_guard.py --audit-refs --blocklist        # branch/tag names
```

### 6. What blocks what

| Surface | Rule | Where |
|---|---|---|
| New pack root under `packs/` | blocked until added to both switch allowlist and archive registry | guard + `check_archive.py` |
| New or changed file in an allowlisted pack | allowed while enabled | guard, Gradle pack validation |
| Restored tooling (`scripts/dpgen`, Ward, `mods/datapack-blocker`, ...) | allowed only when declared in `restored_paths` and enabled | guard + `check_archive.py` |
| Datapack embedded in a mod | always blocked | guard, `embedded-datapack` |
| Removing a pack | allowed, warning + registry must be updated | guard + `check_archive.py` |
| Blocklisted account opening a PR | blocked | guard `--pr` (needs `datapack-approved` label to override) |
| Blocklisted commit identity pushed | blocked | `pre-push` (`--push`) |
| Force-push to a protected branch | blocked | `pre-push` (`PRE_PUSH_FORCE=1`) |
| Archived entry not `disarmed` | blocked | `check_archive.py` |
| Workflow file under `archived/` | blocked | `check_archive.py` |
| A new datapack-shaped test fixture | allowed | `scripts/tests/fixtures/` and `archived/` are exempt |

### 7. Blocking an account

1. Add the login to `blocklist/blocklist.json` under `blocked[]` with `reason`,
   `added_on`, `added_by`, `scope`, `enforcement`. Exact logins only; use
   `ref_patterns` for branch/tag names. Prefer adding the numeric `user_ids`
   too: `gh api users/<login> --jq .id`.
2. Validate: `python3 scripts/repo/datapack_guard.py --audit-refs --blocklist`.
3. Mirror org-wide: the sync workflow runs on the next `core` push, or locally
   `python3 scripts/blocklist_sync.py --check --write` inside `.github`.
4. For a datapack developer discovered by **profile scan** (bio/company contains
   `datapack`, etc.), the sync job opens an issue with the matched token; the
   account is refused (fail-closed) until the issue is resolved. Public profile
   fields only — never private data.

### 8. Changing the active set

```bash
python3 scripts/repo/datapacks_disable.py status
python3 scripts/repo/datapacks_disable.py verify
```

Changing the switch or allowlist is a deliberate policy change with a written
reason. A new pack root needs a matching archive record and allowlist entry;
use `original_path` when returning it to its former location, or `restored_paths`
when the live root comes from a different archived source. Restored tools also
use `restored_paths`. Archive copies stay disarmed. The disable
CLI does not move or delete files, so `verify` will fail until the live paths
are removed or moved back into the archive.

### 9. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `datapack_guard ... fail-closed` | The guard could not read an input (missing git ref, broken blocklist). This is a failure, not a skip. |
| `check_archive: '...' does not exist` | Registry and tree disagree; restore the file or fix the entry. |
| `checkDatapackSwitch failed` | The switch value and marker disagree; `checkArchive` validates allowlisted roots and restored paths. |
| `pre-push: force-push detected` | Protected branch; add commits instead of rewriting history (`docs/MAINTAINER_GUIDE.md`). |
| CI `verify` red | The diff adds an unallowlisted pack, unregistered restored path, datapack in a mod, blocklisted account or archive inconsistency; inspect `guardArchives` output. |
| Source tarball, no `.git` | Diff checks are skipped with a warning; registry and blocklist checks still run. |
