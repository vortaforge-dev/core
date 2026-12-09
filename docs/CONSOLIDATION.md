# Vortex and macroEngine Modules consolidation

This change moves the source trees to `vortaforge-dev/core` while preserving their original main histories as merge parents. Complete observed upstream Git refs, including pull-request refs, are retained in verified recovery bundles:

- `archived/tools/vortex-source/recovery/vortex.bundle`
- `components/macroengine-modules/recovery/macroengine-modules.bundle`

The original Vortex source tree and two historical release ZIPs are preserved under `archived/tools/vortex-source/`; the archived copy remains frozen. A separate Vortex 0.5.0 tree is active under `packs/vortex` as an allowlisted root mapped to the `vortex-source` archive record. The root build discovers and validates its four nested pack/resource-pack roots and emits separate ZIPs; it does not automatically publish them. The archived source's former `.github/` files live under inert `ci-source/`; a nested `.github/` in `packs/vortex` is not a repository-root workflow. `CONSOLIDATION-SOURCES.json` maps the upstream transfer to its archival destinations and records migrated hashes; the active tree is not a substitute for that preserved snapshot. Experimental EOL guards documented for archived source copies do not modify existing installations. See `archived/eol-kit/INSTALLED-WIP.md` for limitations.

`components/macroengine-modules/` is an isolated, still-buildable Fabric module project. Its mixed-use splitter generates intermediate data resources for Fabric builds, rather than reactivating the standalone datapack programme. The original nested workflows remain as inert records; the root `.github/workflows/macroengine-modules.yml` tests the module build in a temporary directory without running a Minecraft server. It uploads short-lived CI build artifacts for review but does not publish releases. The historical public API remains unchanged; the player-name and queue hook targets were corrected to match the current source and are covered by offline tests.

This repository does **not** claim to recreate GitHub issue/PR objects, Actions runs, settings, secrets, access rules or release records. Original release files are retained, but their former release URLs and any external links to deleted repositories would stop working if those repositories are deleted. GitHub service metadata and Actions backup are separate private recovery material. Git bundles restore refs and Git objects, not the full hosting service.

No Minecraft server tests or bot/client connections are permitted. Offline checks and Fabric jar builds do not establish actual in-game behavior.
