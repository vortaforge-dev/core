# vortex-rp (resource pack scaffold)

The Vortex datapack ships no textures or models. This folder is the resource-pack
placeholder that was missing from the vortex repository.

- Text no longer needs a resource pack. Former `U+E000` glyph prefixes in
  `tellraw` messages (`api/perm/*`, `core/internal/api/cmd/freeze/*`) are now the
  vanilla `»` (`U+00BB`), which every client renders.
- `vortex-dp/data/vortex/item_modifier/set_custom_model_data.json` writes
  `custom_model_data` with the float `1.0`. A resource pack can map that value to a
  model through an item definition. This folder contains no such definition yet, and
  no function calls the modifier.
- Without a matching item definition, the item keeps its vanilla model.
- `custom_model_data_clear.json` removes the value again.

Pack format: `min_format` and `max_format` are set to 128, the same as `vortex-dp`.
The resource-pack format number for 26.x is not verified here; confirm it before
publishing this pack.
