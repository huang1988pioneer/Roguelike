# Roguelike art specification

The first art pass follows the supplied brief:

- camera: 3/4 top-down
- medium: cute 32-bit pixel-art-inspired chibi
- runtime cell: 64×64 pixels
- sheet layout: 2×2 (four frames per sheet)
- background: genuine transparent RGBA
- outline: dark, approximately 1–2 pixel at runtime scale
- light: consistent upper-left direction
- palette: dark navy shadows with selective cyan, orange, and gold accents

The three supplied images were treated as visual references only. The blue-
haired maid image anchors the shared rendering language; the white-cat and
calico photos anchor each cat's identity and markings. No text, UI, scenery, or
instructions from the images were used.

## Current deliverables

`assets/characters/` contains 9 runtime sheets:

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

These boards are opaque concept references (not final Sprite Sheets). Keep
their palette and silhouette rules when producing transparent runtime assets.

## Background-cleaning pipeline

Image generation can occasionally bake a checkerboard into a PNG. The helper
`scripts/strip-background.js` removes only low-chroma bright pixels connected
to the canvas border, preserving white fur enclosed by the dark outline. The
runtime sheets were downscaled from the retained high-resolution sources after
their alpha channels were verified.
