# 喵影地牢 Roguelike

This checkout contains a playable Godot 4 vertical slice that implements the
supplied dark-fantasy cat roguelite concept.  The production view combines a
rendered dungeon, generated transparent actors and props, ornate HUD artwork,
dynamic combat, a detailed minimap, missions, inventory, and wave upgrades.

![Latest Godot runtime with generated UI overlays](docs/screenshots/gameplay-runtime-v5-generated-ui.png)

The earlier runtime capture remains available at
[`docs/screenshots/gameplay-runtime-v4.png`](docs/screenshots/gameplay-runtime-v4.png)
for a before/after comparison.

## Included

- 3 playable characters: 三花貓, 白貓, 藍髮女僕
- high-resolution transparent hero cutouts plus generated 1254×1254 party-card
  portraits, 4×4 action, and special
  sheets for all 3 playable characters (`idle`, `walk`, `attack`, `skill`,
  `hurt`, `dash`, `death`, `victory`)
- the active hero and the live party companion both use the generated action
  sheets, including companion auto-attack poses; special sheets drive the
  character-specific skill, defeat, and victory moments
- 3 legacy animation states each: `idle`, `walk`, `attack`, retained as a
  functional fallback
- 3 independently generated shadow-cat enemy renders: archer, rogue, brute,
  plus a generated shadow-boss king for the final wave
- runtime scripts split into catalog, HUD, combat actors, and the scene
  orchestrator so character data and UI construction are no longer duplicated
- generated dungeon room, ornate full-screen HUD, detailed branching minimap,
  layered portrait-panel frames, upgrade-card frames, skill/item icons,
  cat-kingdom base badge, and world loot
- machine-readable inventory at [`assets/characters/manifest.json`](assets/characters/manifest.json)
- concept-driven dark dungeon arena, three enemy archetypes, five-wave run,
  contact damage, minimap, missions, inventory, and functional upgrade cards
- differentiated combat feedback: generated golden paw slash, violet magic
  trail, and cyan ice burst
- enemies launch homing gold, violet, and cyan projectiles with impact damage,
  hit flashes, and floating damage numbers
- character-specific Q skills with area damage and a visible cooldown indicator
- eight live inventory slots with limited charges, tooltips, consumable buffs,
  healing, currency, skill reset, and a damage-absorbing shield
- companion auto-attacks, floating damage/reward numbers, collectible dungeon
  loot (including a generated treasure chest), upgrade intermissions, final
  Boss wave, generated victory/defeat emblems, restart, and Esc pause
- high-detail art-direction boards for the gameplay composition, dungeon
  environment, UI kit, combat effects, and enemy roster in
  [`assets/concepts/`](assets/concepts/)

## Runtime image pipeline

Production bitmap assets live under [`assets/runtime/`](assets/runtime/).
The game loads the generated 4×4 character sheets into `AnimatedSprite2D` for
live idle, walk, attack, skill, and hurt poses, while the special sheets add
dash, ultimate, death, and victory frames. The high-detail cutouts and legacy
64×64 sheets remain available as fallbacks. The HUD,
minimap, upgrade art, combat effects, and loot are separate layers, so gameplay
state remains interactive instead of being baked into one screenshot.

The art constraints and the background-cleaning workflow are recorded in
[`ART_SPEC.md`](ART_SPEC.md). The concept boards in
[`assets/concepts/README.md`](assets/concepts/README.md) remain available in
the in-game gallery for comparison. `scripts/build-runtime-assets.sh` rebuilds
the crops derived from the approved concept boards; generated standalone assets
are documented in [`assets/runtime/README.md`](assets/runtime/README.md).

The latest interface pass adds generated transparent overlays in
[`assets/runtime/ui/`](assets/runtime/ui/): `hud-frame-v3-generated.png`,
`ui-panel-frame-portrait-v1-generated.png`, and
`ui-upgrade-card-frame-v1-generated.png`, plus the circular
`ui-skill-button-frame-v1-generated.png`. They are layered on top of the
procedural Godot controls, so the mission text, inventory slots, skill buttons,
and upgrade cards remain live and selectable.

The party rail now uses the generated high-detail portraits in
[`assets/runtime/portraits/`](assets/runtime/portraits/) rather than the small
legacy crops, while retaining those crops as a load-time fallback.

## Run

Open the folder in Godot 4.7.x and press **Run Project**, or launch the local
`project.godot` directly. In the prototype:

- `WASD` or arrow keys move; walk into a glowing door to change rooms
- `Space` or `Enter` attacks
- `Q` casts the selected character's area skill (5-second cooldown)
- `Shift` performs a directional dash/roll with a short invulnerability window
- `1`, `2`, `3` switch between the three players
- `Esc` pauses or resumes the run
- `R` restarts after defeat or victory
- `G` opens the in-game concept gallery; `Esc` closes it
- click or tap an inventory slot to consume an item; the `xN` badge shows its
  remaining charges
- Android/iOS builds expose an on-screen D-pad, attack, skill, and dash buttons,
  pause button, and tappable character/skill controls

## Cross-platform exports

`export_presets.cfg` contains the reproducible Godot 4.7.2 presets for
Windows Desktop, macOS, Android, and iOS. Exported files are kept in the local
`dist/` folder (which is intentionally ignored by Git so large binaries are
not committed).

```bash
godot --headless --path . --export-release "Windows Desktop"
godot --headless --path . --export-release "macOS"
godot --headless --path . --export-release "Android"
godot --headless --path . --export-release "iOS"
```

The latest verified local build set is `dist/v1.0.5/`:

- `dist/v1.0.5/Roguelike-v1.0.5-windows-x86_64.exe` — Windows PE32+ x86_64
  executable with the project data embedded.
- `dist/v1.0.5/Roguelike-v1.0.5-macos-universal.app` and
  `Roguelike-v1.0.5-macos-universal.zip` — Universal (arm64 + x86_64) macOS
  app, ad-hoc signed for local testing. It is not Developer ID signed or
  notarized.
- `dist/v1.0.5/Roguelike-v1.0.5-android.apk` — Android APK containing arm64
  and armeabi-v7a libraries. This local rebuild has no release keystore and
  is unsigned; sign it before device/distribution use.
- `dist/v1.0.5/Roguelike-v1.0.5-ios-xcode-project.zip` — generated iOS
  Xcode project, `Roguelike-v1.0.5-ios.pck`, and required frameworks. A signed IPA requires
  accepting the local Xcode license and supplying a real Apple Developer Team
  ID, provisioning profile, and signing identity; the current environment
  stopped at that Xcode archive step, so no installable IPA is claimed.

`dist/v1.0.5/SHA256SUMS.txt` records checksums for the distributable files.

v1.0.5 replaces the single-room wave loop with a branching 8-room dungeon:
walk into a glowing door to change scenes, locked doors until the room is
cleared, persistent loot/clears, and a live minimap that matches the real
layout.
