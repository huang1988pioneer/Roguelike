# 喵影地牢 Roguelike

This checkout contains a playable Godot 4 vertical slice that implements the
supplied dark-fantasy cat roguelite concept.  The production view combines a
rendered dungeon, generated transparent actors and props, ornate HUD artwork,
dynamic combat, a detailed minimap, missions, inventory, and wave upgrades.

![Current Godot runtime](docs/screenshots/gameplay-runtime-v2.png)

## Included

- 3 playable characters: 三花貓, 白貓, 藍髮女僕
- high-resolution transparent action renders for all 3 playable characters
- 3 legacy animation states each: `idle`, `walk`, `attack`, retained as a
  functional fallback
- 3 independently generated shadow-cat enemy renders: archer, rogue, brute,
  plus a generated shadow-boss king for the final wave
- generated dungeon room, ornate full-screen HUD, detailed branching minimap,
  upgrade cards, skill/item icons, cat-kingdom base badge, and world loot
- machine-readable inventory at [`assets/characters/manifest.json`](assets/characters/manifest.json)
- concept-driven dark dungeon arena, three enemy archetypes, five-wave run,
  contact damage, minimap, missions, inventory, and functional upgrade cards
- differentiated combat feedback: generated golden paw slash, violet magic
  trail, and cyan ice burst
- character-specific Q skills with area damage and a visible cooldown indicator
- companion auto-attacks, floating damage/reward numbers, collectible dungeon
  loot (including a generated treasure chest), upgrade intermissions, final
  Boss wave, generated victory/defeat emblems, restart, and Esc pause
- high-detail art-direction boards for the gameplay composition, dungeon
  environment, UI kit, combat effects, and enemy roster in
  [`assets/concepts/`](assets/concepts/)

## Runtime image pipeline

Production bitmap assets live under [`assets/runtime/`](assets/runtime/).
The game loads the character/enemy cutouts directly into `Sprite2D`, while the
legacy 64×64 sheets remain available if frame animation is preferred. The HUD,
minimap, upgrade art, combat effects, and loot are separate layers, so gameplay
state remains interactive instead of being baked into one screenshot.

The art constraints and the background-cleaning workflow are recorded in
[`ART_SPEC.md`](ART_SPEC.md). The concept boards in
[`assets/concepts/README.md`](assets/concepts/README.md) remain available in
the in-game gallery for comparison. `scripts/build-runtime-assets.sh` rebuilds
the crops derived from the approved concept boards; generated standalone assets
are documented in [`assets/runtime/README.md`](assets/runtime/README.md).

## Run

Open the folder in Godot 4.7.x and press **Run Project**, or launch the local
`project.godot` directly. In the prototype:

- `WASD` or arrow keys move
- `Space` or `Enter` attacks
- `Q` casts the selected character's area skill (5-second cooldown)
- `1`, `2`, `3` switch between the three players
- `Esc` pauses or resumes the run
- `R` restarts after defeat or victory
- `G` opens the in-game concept gallery; `Esc` closes it
