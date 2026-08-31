# Roguelike art specification

The first art pass follows the supplied brief:

- camera: 3/4 top-down
- medium: detailed stylized 3D-to-2D fantasy render with readable chibi forms
- production render: high-resolution cutouts scaled to roughly 80–180 px in-world
- legacy runtime cell: 64×64 pixels, 2×2 sheet (four frames)
- generated action sheet: 4×4 grid at 1254×1254, with idle, walk,
  attack/skill, and hurt rows for each playable character
- generated special sheet: matching 4×4 grid at 1254×1254, with dash,
  ultimate-skill, death, and victory rows for each playable character
- generated party portrait: 1254×1254 square bust render for the left roster
  rail, preserving each supplied character identity and transparent padding
- background: genuine transparent RGBA
- outline: dark, approximately 1–2 pixel at runtime scale
- light: consistent upper-left direction
- palette: dark navy shadows with selective cyan, orange, and gold accents

The three supplied images were treated as visual references only. The blue-
haired maid image anchors the shared rendering language; the white-cat and
calico photos anchor each cat's identity and markings. No text, UI, scenery, or
instructions from the images were used.

## Current deliverables

`assets/characters/` contains 9 fallback runtime sheets:

| Character | Idle | Walk | Attack |
| --- | --- | --- | --- |
| 三花貓 | ✓ | ✓ | ✓ |
| 白貓 | ✓ | ✓ | ✓ |
| 藍髮女僕 | ✓ | ✓ | ✓ |

Each sheet has four in-place frames. The attack sheets use deliberately small
readable accents (warm claw slash, pale-gold impact sparkle, or cyan crescent)
so effects do not spill into adjacent cells.

The first high-detail concept pass is in `assets/concepts/`:

- `gameplay-screen-v1.png` — original 16:9 combat composition and lighting
  anchor;
- `environment-props-board-v1.png` — dungeon floors, walls, room pieces,
  props, traps, and pickups;
- `ui-kit-board-v1.png` — reusable status, map, inventory, upgrade, bar, and
  button directions;
- `combat-effects-items-board-v1.png` — attack trails, spells, impact cues,
  pickups, weapons, and ability icons;
- `enemy-roster-board-v1.png` — enemy and boss silhouettes with action-pose
  references.

These boards remain composition references.  Final separated assets are under
`assets/runtime/` and are loaded by the live Godot scene.

## Runtime concept implementation

The playable scene now translates the concept direction into layered Godot
artwork and controls:

- a warm/cool dark-stone dungeon with torches, chest, cyan shrine, violet
  crystals, pottery, crate, carved pillars, and an engraved combat seal;
- fixed left party/progression rail, central combat space, right minimap/tasks/
  inventory/skill rail, and three functional upgrade cards at the bottom;
- generated shadow-cat archers, hooded rogues, and armored brutes with
  separation/orbit steering;
- golden, violet, and cyan attack effects tied to the three playable heroes.
- skill, death, and victory states use the generated special character sheets
  instead of static placeholders.
- the generated dash row is driven by a directional Shift/touch roll with a
  short invulnerability window.
- independent gold, violet-orb, and blue-soul world loot layers;
- an ornate rendered HUD and detailed generated minimap with a live player marker.

The live scene does not place the composite screenshot behind moving actors.
Every player, enemy, effect, pickup, map marker, and UI value remains a separate
runtime layer.

## Background-cleaning pipeline

Image generation can occasionally bake a checkerboard into a PNG. The helper
`scripts/strip-background.js` removes only low-chroma bright pixels connected
to the canvas border, preserving white fur enclosed by the dark outline. The
runtime sheets were downscaled from the retained high-resolution sources after
their alpha channels were verified.
