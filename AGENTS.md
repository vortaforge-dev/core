# Agent guidance for vortaforge-dev/core

- Read `docs/ARCHIVAL.md` and `archived/README.md` before changing datapacks,
  archived content, archive registry entries, or the datapack kill switch.
- Archived project copies are frozen and disarmed. Preserve their source,
  provenance, licence, recovery bundles, and registry mappings. Do not delete or
  rewrite archive snapshots as cleanup; propose a reviewed plan instead.
- Only explicitly allowlisted roots under `packs/` are active. Do not re-enable
  or add datapacks by changing a single file: update the switch, registry,
  provenance/watermarks, tests, and docs together.
- Use targeted validation first:
  - `python3 -m unittest discover -s scripts/tests -v`
  - `python3 scripts/repo/check_archive.py --strict`
  - `python3 scripts/repo/datapacks_disable.py verify`
  - the relevant pack checks. See `.github/workflows/quality.yml` for the
    authoritative CI sequence.
- `./gradlew ci` is the full build entry point; document environment blockers
  rather than weakening or skipping CI checks.
- Never run the Ward Minecraft server harness on a developer or production
  machine. Follow `scripts/README.md` and the isolated GitHub Actions workflow.
- Keep project-specific rules in the nearest `AGENTS.md`; nested guidance (for
  example `packs/vortex/AGENTS.md`) supplements this file.
