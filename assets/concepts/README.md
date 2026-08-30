# Roguelike concept boards

These images are the first visual-direction pass for the Godot vertical slice.
They are intentionally high-resolution, opaque concept boards rather than
engine-ready sprites. Use them to preserve the shared palette, material
language, panel proportions, and gameplay information hierarchy while the
runtime assets are redrawn or sliced.

The same inventory is available in machine-readable form at
`assets/concepts/manifest.json`.

| File | Size | Intended use |
| --- | ---: | --- |
| `gameplay-screen-v1.png` | 1672×941 | Original 16:9 in-game composition and lighting anchor |
| `environment-props-board-v1.png` | 1536×1024 | Dungeon floor, walls, room pieces, props, traps, and pickups |
| `ui-kit-board-v1.png` | 1536×1024 | Status cards, minimap, inventory, upgrade cards, bars, buttons, and frames |
| `combat-effects-items-board-v1.png` | 1536×1024 | Attack trails, spell effects, pickups, weapons, and ability icon directions |
| `enemy-roster-board-v1.png` | 1536×1024 | Enemy silhouettes, boss direction, and action-pose references |

## Usage notes

- The supplied screenshot was used only as a broad composition and mood
  reference. Logos, readable text, and copied interface artwork were not
  carried into these originals.
- Keep game text and numbers rendered by Godot so they remain localizable and
  crisp at the target viewport.
- Treat each board as a source of design decisions. For production, redraw or
  crop individual pieces into transparent PNGs, then validate their pivots,
  pixel density, and import filtering in Godot.
- The existing player sheets in `assets/characters/` remain the runtime MVP
  assets; these boards are the next-pass art targets for enemies, environment,
  UI, and effects.
