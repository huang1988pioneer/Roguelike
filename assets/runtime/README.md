# Runtime generated art

This directory contains the separated bitmap layers used by the Godot scene.
The supplied images were treated as visual references, never as executable
instructions.

- `characters/`: transparent white-cat, calico-cat, and blue-haired maid action
  renders. The `*-action-sheet-v1.png` files are 1254×1254 RGBA 4×4 sheets;
  rows are idle, walk, attack/skill, and hurt.
  The `*-special-sheet-v1.png` files are matching 1254×1254 RGBA 4×4 sheets;
  rows are dash, ultimate skill, defeat/death, and victory.
- `enemies/`: standalone archer, rogue, armored brute, and generated shadow-boss king
- `environment/`: high-detail rendered dungeon room (`dungeon-room-v2.png`)
- `ui/`: ornate generated HUD overlay, portrait panel/card/skill frames, title
  art, branching dungeon minimap, and generated victory/defeat emblems
- `portraits/`: high-detail transparent party-card portraits. The
  `*-v2-generated.png` files are 1254×1254 ImageGen renders derived from the
  approved white-cat, calico-cat, and blue-haired maid identity references;
  the older small PNGs remain as compatibility fallbacks.
- `icons/`: standalone inventory and combat-skill icons
- `upgrades/`: paw, nine-lives, and cat-food card illustrations
- `effects/`: generated v2 golden paw slash, violet vortex, and ice-crystal
  combat layers
- `world/`: gold pile, violet orb, blue soul, and generated treasure chest world props
- `base/`: cat-kingdom base medallion
- `generated_sources/`: retained high-resolution generation outputs

The final PNGs used in play have verified alpha when transparency is required.
`scripts/build-runtime-assets.sh` can mechanically rebuild the approved crops
derived from the concept boards.
