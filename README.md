# Roguelike player art prototype

This checkout contains a small, executable Godot 4 prototype built around the
first consistent player-art pass for a 2D top-down roguelike. The repository
started without an existing game project; the current scene is deliberately a
focused vertical slice rather than a claim that the full production game is
finished.

## Included

- 3 playable characters: 三花貓, 白貓, 藍髮女僕
- 3 animation states each: `idle`, `walk`, `attack`
- 4 frames per state, arranged as a 2×2 sheet
- runtime PNGs are 128×128 RGBA (64×64 per frame)
- high-resolution sources and the shared character anchor sheet
- machine-readable inventory at [`assets/characters/manifest.json`](assets/characters/manifest.json)
- code-drawn dungeon arena, enemy wave loop, contact damage, and HUD
- high-detail art-direction boards for the gameplay composition, dungeon
  environment, UI kit, combat effects, and enemy roster in
  [`assets/concepts/`](assets/concepts/)

## Godot import

For each runtime sheet, use a `Sprite2D` or `AnimatedSprite2D` with two
horizontal and two vertical frames. Set the project or texture filter to
**Nearest** and disable repeat. Suggested frame rates are in the manifest.

The art constraints and the background-cleaning workflow are recorded in
[`ART_SPEC.md`](ART_SPEC.md). The concept boards in
[`assets/concepts/README.md`](assets/concepts/README.md) are visual targets and
are available in the in-game concept gallery. The latest gameplay board opens
automatically at launch; press **Esc** to enter the playable slice or **G** to
reopen the gallery. The next natural production pass is Hurt/Death/Roll, then
transparent tiles, UI components, and combat effects.

## Run

Open the folder in Godot 4.7.x and press **Run Project**, or launch the local
`project.godot` directly. In the prototype:

- `WASD` or arrow keys move
- `Space` or `Enter` attacks
- `1`, `2`, `3` switch between the three players
- `R` restarts after defeat
- `G` opens the in-game concept gallery; `Esc` closes it
