# `packs/` — active allowlisted packs

Datapack support is enabled for the 13 top-level roots listed in
[`../datapacks.disabled.json`](../datapacks.disabled.json). Each root must also
be mapped to a frozen archive record in
[`../archived/archive.json`](../archived/archive.json). The archive copies
remain `disarmed: true`; restoring a separate live copy does not re-arm the
historical files or certify the live pack as safe.

The `vortex/` root is the active Vortex 0.5.0 source tree. It contains four
nested pack roots, each built separately:

| Source directory under `packs/` | Output ZIP |
|---|---|
| `vortex/vortex-dp/` | `vortex-vortex-dp.zip` |
| `vortex/vortex-dp-1.21.8/` | `vortex-vortex-dp-1.21.8.zip` |
| `vortex/examples/vortex-example/` | `vortex-examples-vortex-example.zip` |
| `vortex/resourcepack/` | `vortex-resourcepack.zip` |

## Build and install

Run the guarded pack build from the repository root:

```bash
./gradlew zipPacks -PconfirmZip=yes
```

Gradle validates the pack metadata and references, then scans every directory
under `packs/` containing `pack.mcmeta` and writes one ZIP per pack to
`build/packs-dist/`. `checkPacks` validates one pack at a time, so calls in the
example to functions/tags in the separate Vortex library produce expected,
non-fatal external-pack warnings. A repository safeguard test resolves those
`vortex:` references against `vortex-dp/`; do not treat the pack-local warnings
as missing Vortex functions. Datapacks need a no-op `_vc_origin.mcfunction`
provenance watermark; the resource-pack-only Vortex directory is exempt.
Packaging removes watermarks only from a disposable build copy and never edits
`packs/`.

Install a datapack ZIP in a world's `datapacks/` directory. Install a resource
pack ZIP through Minecraft's resource-pack UI. Review any included pack
documentation for dependencies and check each `pack.mcmeta` for its target
version before use. The Vortex example requires Vortex 0.5 or newer.

The canonical offline verification and packaging graph is:

```bash
./gradlew ci -PconfirmZip=yes
```

CI produces short-lived build artifacts; it does not publish pack releases.
The landing page intentionally shows no pack download cards until verified
release assets are available. Datapacks execute with server authority and have
no sandbox or type system; read [`../SECURITY.md`](../SECURITY.md) and the
historical risk notes before installing one.

## Archive and policy

Historical copies are preserved under `../archived/` and remain disarmed.
Do not copy a pack into a new top-level root without updating both the switch
allowlist and its archive-registry mapping. Datapacks embedded in `mods/` remain
blocked regardless of the switch. See [`../docs/ARCHIVAL.md`](../docs/ARCHIVAL.md)
and [`../CONTRIBUTING.md`](../CONTRIBUTING.md) for the full rules.
