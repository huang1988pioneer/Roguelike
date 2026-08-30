# Playable character art pack

This directory contains the first playable-art pass for the three supplied
character references:

- `calico` — 三花貓, agile melee
- `white` — 白貓, tank/support
- `maid` — 藍髮女僕, ranged/ice

Each runtime sheet is a 128×128 RGBA PNG with an implicit 2×2 layout. Every
cell is 64×64, so Godot can load it with `hframes = 2` and `vframes = 2`.
The animation names, paths, and suggested frame rates are in
[`manifest.json`](manifest.json).

High-resolution generated sources are kept in `source/`; the approved three-
character consistency anchor is in `reference/players-anchor-sheet.png`.
The source files are intentionally retained so later Walk/Attack/Hurt/Death
passes can use the same identity anchors instead of reinterpreting the cats.

## Import checklist

For Godot 4, set texture filtering to **Nearest** (project-wide or on each
`Sprite2D`) and disable texture repetition. Use the sheet dimensions from the
manifest rather than relying on an editor auto-detect.
