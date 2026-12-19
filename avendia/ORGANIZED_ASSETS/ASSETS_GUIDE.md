# ORGANIZED_ASSETS — Game Asset Guide

> Auto-generated on 2026-12-18 17:24 | Total assets: **1002 files** (backgrounds: 4, characters: 192, enemies: 433, items: 350, props: 2, tilesets: 2, ui: 1, vfx: 18)

## Usage Note for Claude

Read this guide before writing scene, texture, tileset, animation, or sprite-slicing code:
- All images are **RGBA PNGs** at their **native source dimensions** (nothing was resized or scaled). Use **Nearest-Neighbor** filtering in-engine to keep pixel art crisp.
- **Characters (`characters/knight/`, `characters/mage/`):** Individual frame PNGs are `128x128` for every animation **except `death/`**, which uses a larger `256x256` canvas — adjust pivot/origin accordingly when switching to death animations. Note `knight/attack/` is `attack0..attack3` (source `attack4.png` mapped to `attack3.png`), and `mage/attack_extra/` is 0-indexed (`0..6`).
- **Enemies (`enemies/<name>/`):** Every monster ships in **three equivalent formats** (all `128x128` frames, verified 100% consistent): combined atlas (`<name>_sheet.png` + TexturePacker JSON `<name>_sheet.json`), horizontal strips (`<name>_<anim>_strip.png`), and individual frames (`<anim>/<name>_<anim>_XX.png`). Prefer the atlas JSON or strips for engine import.
- **Tilesets (`tilesets/`):** Both sheets are **32×32** (`11x5` grid, **47 filled tiles**, 8 transparent empty cells) — standard 47-tile blob autotile layout.
- **Items (`items/`):** All 350 icons are `48x48` (originally 16×16 logical pixel art pre-scaled 3× by the source pack). Scale down by 1/3 with Nearest-Neighbor only if your HUD uses 16×16 icons.
- **UI Atlas (`ui/medieval_ui_sheet_16x16.png`):** Aligned strictly to a **16×16** base grid (16 columns × 8 rows) with multi-cell widgets; use the cell map below instead of uniform 1×1 slicing for panels, buttons, candles, and swords.
- **VFX (`vfx/`):** `mage_fire/` (`32x32`, 9 frames) and `mage_fire_extra/` (`128x128`, 9 frames) were extracted from `Characters/Mage/` for clean engine separation.

## Folder Structure

```text
ORGANIZED_ASSETS/
├── ASSETS_GUIDE.md
├── backgrounds/                  # 4 parallax layers (320x320 RGBA)
│   ├── clouds.png
│   ├── grass_mountains.png
│   ├── rock_mountains.png
│   └── sky.png
├── characters/                   # 2 playable characters (192 frames)
│   ├── knight/                   # knight.png + attack, attack_extra, climb, death, high_jump, hurt, idle, jump, push, run, run_attack, walk, walk_attack
│   └── mage/                     # mage.png + attack, attack_extra, climb, death, high_jump, hurt, idle, jump, push, run, run_attack, walk, walk_attack
├── enemies/                      # 12 monsters (421 PNGs + 12 JSON atlases)
│   ├── cactus/   # cactus_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── crab/   # crab_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── cyclops/   # cyclops_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── fire_imp/   # fire_imp_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── frog/   # frog_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── haunted_sword/   # haunted_sword_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── mimic/   # mimic_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── mole/   # mole_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── owl/   # owl_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── rat/   # rat_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   ├── sandworm/   # sandworm_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
│   └── scorpion/   # scorpion_sheet.png/.json, *_strip.png, attack/death/hit/idle/move/
├── items/                        # 350 item icons (48x48 RGBA, 39 type groups)
├── props/
│   ├── grass_tree_01.png         # 64x96 RGBA (left tree, split from Trees.png)
│   └── grass_tree_02.png         # 64x96 RGBA (right tree, split from Trees.png)
├── tilesets/
│   ├── grass_inside_32x32.png    # 352x160 (11x5 grid, 47-tile blob autotile)
│   └── grass_outside_32x32.png   # 352x160 (11x5 grid, 47-tile blob autotile)
├── ui/
│   └── medieval_ui_sheet_16x16.png  # 256x128 (16x8 grid, 16px base cell)
└── vfx/                          # 18 spell VFX frames (extracted from Mage)
    ├── mage_fire/                # 9 frames (32x32 RGBA projectile)
    └── mage_fire_extra/          # 9 frames (128x128 RGBA impact burst)
```

## UI Atlas Cell Map (`ui/medieval_ui_sheet_16x16.png`, 16×16 px cells)

| Element | Grid Coords (col, row) | Cell Span | Pixel Rect (x, y, w, h) |
| :--- | :--- | :--- | :--- |
| Hanging wooden panel | (0, 0) | 5 × 6 | `(0, 0, 80, 96)` |
| Health bar | (0, 6) | 4 × 1 | `(0, 96, 64, 16)` |
| Small dark UI glyphs (`‖`, `▶`, `‖`, `▶`) | (0..3, 7) | 1 × 1 ea. | `(0..48, 112, 16, 16)` |
| Light wood square buttons (normal/pressed: `▶`, `‖`, `+`, `✓`, `×`, `-`, `?`, `$`) | (5..8, 0..3) | 1 × 1 ea. | `(80..128, 0..48, 16, 16)` |
| Dark wood square buttons (normal/pressed: `▶`, `‖`, `+`, `✓`, `×`, `-`, `?`, `$`) | (9..12, 0..3) | 1 × 1 ea. | `(144..192, 0..48, 16, 16)` |
| Dark frame corners (thin & thick sets) | (5..8, 4..7) | 1 × 1 ea. | `(80..128, 64..112, 16, 16)` |
| Light frame corners (thin & thick sets) | (9..12, 4..7) | 1 × 1 ea. | `(144..192, 64..112, 16, 16)` |
| Candles (silver & dark base) | (13, 0), (14, 0) | 1 × 2 ea. | `(208, 0, 16, 32)`, `(224, 0, 16, 32)` |
| Swords (upright & inverted) | (15, 0), (13, 2) | 1 × 2 ea. | `(240, 0, 16, 32)`, `(208, 32, 16, 32)` |
| Small wooden sign | (14, 2) | 2 × 2 | `(224, 32, 32, 32)` |
| Standalone icons (`+`, `✓`, `?`, home, `×`, audio, `-`, gear, mute, `$`, `‖`, `▶`) | (13..15, 4..7) | 1 × 1 ea. | `(208..240, 64..112, 16, 16)` |

## Asset Catalog Table

| Relative Path | Category | Total Size (WxH) | Inferred Frame/Tile Size | Source Pack | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `backgrounds/clouds.png` | backgrounds | 320x320 | 320x320 (single layer) | `Backgrounds` | Parallax layer with RGBA transparency |
| `backgrounds/grass_mountains.png` | backgrounds | 320x320 | 320x320 (single layer) | `Backgrounds` | Parallax layer with RGBA transparency |
| `backgrounds/rock_mountains.png` | backgrounds | 320x320 | 320x320 (single layer) | `Backgrounds` | Parallax layer with RGBA transparency |
| `backgrounds/sky.png` | backgrounds | 320x320 | 320x320 (single layer) | `Backgrounds` | Opaque sky backdrop (no transparency) |
| `characters/knight/knight.png` | characters | 128x128 | 128x128 (single sprite) | `Characters/Knight` | Base/reference sprite for knight |
| `characters/knight/attack/` | characters | 128x128 ea. | 128x128 (4 frames) | `Characters/Knight` | 4 frames (0..3); Source attack4.png mapped to attack3.png per user rename; 0-indexed sequence |
| `characters/knight/attack_extra/` | characters | 128x128 ea. | 128x128 (8 frames) | `Characters/Knight` | 8 frames (1..8) |
| `characters/knight/climb/` | characters | 128x128 ea. | 128x128 (4 frames) | `Characters/Knight` | 4 frames (1..4) |
| `characters/knight/death/` | characters | 256x256 ea. | 256x256 (10 frames) | `Characters/Knight` | 10 frames (1..10); Larger 256x256 canvas than standard 128x128 frames |
| `characters/knight/high_jump/` | characters | 128x128 ea. | 128x128 (12 frames) | `Characters/Knight` | 12 frames (1..12) |
| `characters/knight/hurt/` | characters | 128x128 ea. | 128x128 (4 frames) | `Characters/Knight` | 4 frames (1..4) |
| `characters/knight/idle/` | characters | 128x128 ea. | 128x128 (12 frames) | `Characters/Knight` | 12 frames (1..12) |
| `characters/knight/jump/` | characters | 128x128 ea. | 128x128 (7 frames) | `Characters/Knight` | 7 frames (1..7) |
| `characters/knight/push/` | characters | 128x128 ea. | 128x128 (4 frames) | `Characters/Knight` | 4 frames (1..4) |
| `characters/knight/run/` | characters | 128x128 ea. | 128x128 (8 frames) | `Characters/Knight` | 8 frames (1..8) |
| `characters/knight/run_attack/` | characters | 128x128 ea. | 128x128 (8 frames) | `Characters/Knight` | 8 frames (1..8) |
| `characters/knight/walk/` | characters | 128x128 ea. | 128x128 (6 frames) | `Characters/Knight` | 6 frames (1..6) |
| `characters/knight/walk_attack/` | characters | 128x128 ea. | 128x128 (6 frames) | `Characters/Knight` | 6 frames (1..6) |
| `characters/mage/mage.png` | characters | 128x128 | 128x128 (single sprite) | `Characters/Mage` | Base/reference sprite for mage |
| `characters/mage/attack/` | characters | 128x128 ea. | 128x128 (7 frames) | `Characters/Mage` | 7 frames (1..7) |
| `characters/mage/attack_extra/` | characters | 128x128 ea. | 128x128 (7 frames) | `Characters/Mage` | 7 frames (0..6); 0-indexed sequence |
| `characters/mage/climb/` | characters | 128x128 ea. | 128x128 (4 frames) | `Characters/Mage` | 4 frames (1..4) |
| `characters/mage/death/` | characters | 256x256 ea. | 256x256 (10 frames) | `Characters/Mage` | 10 frames (1..10); Larger 256x256 canvas than standard 128x128 frames |
| `vfx/mage_fire/` | vfx | 32x32 ea. | 32x32 (9 frames) | `Characters/Mage` | 9 frames (1..9); Extracted from Characters/Mage/Fire (flame projectile) |
| `vfx/mage_fire_extra/` | vfx | 128x128 ea. | 128x128 (9 frames) | `Characters/Mage` | 9 frames (1..9); Extracted from Characters/Mage/Fire_Extra (fire impact/burst) |
| `characters/mage/high_jump/` | characters | 128x128 ea. | 128x128 (12 frames) | `Characters/Mage` | 12 frames (1..12) |
| `characters/mage/hurt/` | characters | 128x128 ea. | 128x128 (4 frames) | `Characters/Mage` | 4 frames (1..4) |
| `characters/mage/idle/` | characters | 128x128 ea. | 128x128 (14 frames) | `Characters/Mage` | 14 frames (1..14) |
| `characters/mage/jump/` | characters | 128x128 ea. | 128x128 (7 frames) | `Characters/Mage` | 7 frames (1..7) |
| `characters/mage/push/` | characters | 128x128 ea. | 128x128 (4 frames) | `Characters/Mage` | 4 frames (1..4) |
| `characters/mage/run/` | characters | 128x128 ea. | 128x128 (8 frames) | `Characters/Mage` | 8 frames (1..8) |
| `characters/mage/run_attack/` | characters | 128x128 ea. | 128x128 (8 frames) | `Characters/Mage` | 8 frames (1..8) |
| `characters/mage/walk/` | characters | 128x128 ea. | 128x128 (6 frames) | `Characters/Mage` | 6 frames (1..6) |
| `characters/mage/walk_attack/` | characters | 128x128 ea. | 128x128 (6 frames) | `Characters/Mage` | 6 frames (1..6) |
| `enemies/cactus/cactus_sheet.png` | enemies | 1024x640 | 128x128 (29 frames) | `Monsters/cactus` | Combined sprite sheet matching cactus_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/cactus/cactus_attack_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/cactus` | Horizontal strip for cactus attack |
| `enemies/cactus/cactus_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/cactus` | Horizontal strip for cactus death |
| `enemies/cactus/cactus_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/cactus` | Horizontal strip for cactus hit |
| `enemies/cactus/cactus_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/cactus` | Horizontal strip for cactus idle |
| `enemies/cactus/cactus_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/cactus` | Horizontal strip for cactus move |
| `enemies/cactus/attack/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/cactus` | Individual frames matching cactus_attack_strip.png |
| `enemies/cactus/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/cactus` | Individual frames matching cactus_death_strip.png |
| `enemies/cactus/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/cactus` | Individual frames matching cactus_hit_strip.png |
| `enemies/cactus/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/cactus` | Individual frames matching cactus_idle_strip.png |
| `enemies/cactus/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/cactus` | Individual frames matching cactus_move_strip.png |
| `enemies/crab/crab_sheet.png` | enemies | 1024x640 | 128x128 (29 frames) | `Monsters/crab` | Combined sprite sheet matching crab_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/crab/crab_attack_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/crab` | Horizontal strip for crab attack |
| `enemies/crab/crab_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/crab` | Horizontal strip for crab death |
| `enemies/crab/crab_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/crab` | Horizontal strip for crab hit |
| `enemies/crab/crab_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/crab` | Horizontal strip for crab idle |
| `enemies/crab/crab_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/crab` | Horizontal strip for crab move |
| `enemies/crab/attack/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/crab` | Individual frames matching crab_attack_strip.png |
| `enemies/crab/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/crab` | Individual frames matching crab_death_strip.png |
| `enemies/crab/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/crab` | Individual frames matching crab_hit_strip.png |
| `enemies/crab/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/crab` | Individual frames matching crab_idle_strip.png |
| `enemies/crab/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/crab` | Individual frames matching crab_move_strip.png |
| `enemies/cyclops/cyclops_sheet.png` | enemies | 1024x640 | 128x128 (30 frames) | `Monsters/cyclops` | Combined sprite sheet matching cyclops_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/cyclops/cyclops_attack_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/cyclops` | Horizontal strip for cyclops attack |
| `enemies/cyclops/cyclops_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/cyclops` | Horizontal strip for cyclops death |
| `enemies/cyclops/cyclops_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/cyclops` | Horizontal strip for cyclops hit |
| `enemies/cyclops/cyclops_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/cyclops` | Horizontal strip for cyclops idle |
| `enemies/cyclops/cyclops_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/cyclops` | Horizontal strip for cyclops move |
| `enemies/cyclops/attack/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/cyclops` | Individual frames matching cyclops_attack_strip.png |
| `enemies/cyclops/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/cyclops` | Individual frames matching cyclops_death_strip.png |
| `enemies/cyclops/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/cyclops` | Individual frames matching cyclops_hit_strip.png |
| `enemies/cyclops/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/cyclops` | Individual frames matching cyclops_idle_strip.png |
| `enemies/cyclops/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/cyclops` | Individual frames matching cyclops_move_strip.png |
| `enemies/fire_imp/fire_imp_sheet.png` | enemies | 896x640 | 128x128 (29 frames) | `Monsters/fire_imp` | Combined sprite sheet matching fire_imp_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/fire_imp/fire_imp_attack_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/fire_imp` | Horizontal strip for fire_imp attack |
| `enemies/fire_imp/fire_imp_death_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/fire_imp` | Horizontal strip for fire_imp death |
| `enemies/fire_imp/fire_imp_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/fire_imp` | Horizontal strip for fire_imp hit |
| `enemies/fire_imp/fire_imp_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/fire_imp` | Horizontal strip for fire_imp idle |
| `enemies/fire_imp/fire_imp_move_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/fire_imp` | Horizontal strip for fire_imp move |
| `enemies/fire_imp/attack/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/fire_imp` | Individual frames matching fire_imp_attack_strip.png |
| `enemies/fire_imp/death/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/fire_imp` | Individual frames matching fire_imp_death_strip.png |
| `enemies/fire_imp/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/fire_imp` | Individual frames matching fire_imp_hit_strip.png |
| `enemies/fire_imp/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/fire_imp` | Individual frames matching fire_imp_idle_strip.png |
| `enemies/fire_imp/move/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/fire_imp` | Individual frames matching fire_imp_move_strip.png |
| `enemies/frog/frog_sheet.png` | enemies | 1024x640 | 128x128 (30 frames) | `Monsters/frog` | Combined sprite sheet matching frog_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/frog/frog_attack_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/frog` | Horizontal strip for frog attack |
| `enemies/frog/frog_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/frog` | Horizontal strip for frog death |
| `enemies/frog/frog_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/frog` | Horizontal strip for frog hit |
| `enemies/frog/frog_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/frog` | Horizontal strip for frog idle |
| `enemies/frog/frog_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/frog` | Horizontal strip for frog move |
| `enemies/frog/attack/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/frog` | Individual frames matching frog_attack_strip.png |
| `enemies/frog/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/frog` | Individual frames matching frog_death_strip.png |
| `enemies/frog/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/frog` | Individual frames matching frog_hit_strip.png |
| `enemies/frog/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/frog` | Individual frames matching frog_idle_strip.png |
| `enemies/frog/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/frog` | Individual frames matching frog_move_strip.png |
| `enemies/haunted_sword/haunted_sword_sheet.png` | enemies | 896x640 | 128x128 (29 frames) | `Monsters/haunted_sword` | Combined sprite sheet matching haunted_sword_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/haunted_sword/haunted_sword_attack_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/haunted_sword` | Horizontal strip for haunted_sword attack |
| `enemies/haunted_sword/haunted_sword_death_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/haunted_sword` | Horizontal strip for haunted_sword death |
| `enemies/haunted_sword/haunted_sword_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/haunted_sword` | Horizontal strip for haunted_sword hit |
| `enemies/haunted_sword/haunted_sword_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/haunted_sword` | Horizontal strip for haunted_sword idle |
| `enemies/haunted_sword/haunted_sword_move_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/haunted_sword` | Horizontal strip for haunted_sword move |
| `enemies/haunted_sword/attack/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/haunted_sword` | Individual frames matching haunted_sword_attack_strip.png |
| `enemies/haunted_sword/death/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/haunted_sword` | Individual frames matching haunted_sword_death_strip.png |
| `enemies/haunted_sword/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/haunted_sword` | Individual frames matching haunted_sword_hit_strip.png |
| `enemies/haunted_sword/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/haunted_sword` | Individual frames matching haunted_sword_idle_strip.png |
| `enemies/haunted_sword/move/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/haunted_sword` | Individual frames matching haunted_sword_move_strip.png |
| `enemies/mimic/mimic_sheet.png` | enemies | 1024x640 | 128x128 (30 frames) | `Monsters/mimic` | Combined sprite sheet matching mimic_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/mimic/mimic_attack_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/mimic` | Horizontal strip for mimic attack |
| `enemies/mimic/mimic_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/mimic` | Horizontal strip for mimic death |
| `enemies/mimic/mimic_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/mimic` | Horizontal strip for mimic hit |
| `enemies/mimic/mimic_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/mimic` | Horizontal strip for mimic idle |
| `enemies/mimic/mimic_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/mimic` | Horizontal strip for mimic move |
| `enemies/mimic/attack/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/mimic` | Individual frames matching mimic_attack_strip.png |
| `enemies/mimic/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/mimic` | Individual frames matching mimic_death_strip.png |
| `enemies/mimic/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/mimic` | Individual frames matching mimic_hit_strip.png |
| `enemies/mimic/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/mimic` | Individual frames matching mimic_idle_strip.png |
| `enemies/mimic/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/mimic` | Individual frames matching mimic_move_strip.png |
| `enemies/mole/mole_sheet.png` | enemies | 1024x640 | 128x128 (30 frames) | `Monsters/mole` | Combined sprite sheet matching mole_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/mole/mole_attack_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/mole` | Horizontal strip for mole attack |
| `enemies/mole/mole_death_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/mole` | Horizontal strip for mole death |
| `enemies/mole/mole_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/mole` | Horizontal strip for mole hit |
| `enemies/mole/mole_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/mole` | Horizontal strip for mole idle |
| `enemies/mole/mole_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/mole` | Horizontal strip for mole move |
| `enemies/mole/attack/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/mole` | Individual frames matching mole_attack_strip.png |
| `enemies/mole/death/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/mole` | Individual frames matching mole_death_strip.png |
| `enemies/mole/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/mole` | Individual frames matching mole_hit_strip.png |
| `enemies/mole/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/mole` | Individual frames matching mole_idle_strip.png |
| `enemies/mole/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/mole` | Individual frames matching mole_move_strip.png |
| `enemies/owl/owl_sheet.png` | enemies | 896x640 | 128x128 (28 frames) | `Monsters/owl` | Combined sprite sheet matching owl_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/owl/owl_attack_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/owl` | Horizontal strip for owl attack |
| `enemies/owl/owl_death_strip.png` | enemies | 896x128 | 128x128 (7 frames) | `Monsters/owl` | Horizontal strip for owl death |
| `enemies/owl/owl_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/owl` | Horizontal strip for owl hit |
| `enemies/owl/owl_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/owl` | Horizontal strip for owl idle |
| `enemies/owl/owl_move_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/owl` | Horizontal strip for owl move |
| `enemies/owl/attack/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/owl` | Individual frames matching owl_attack_strip.png |
| `enemies/owl/death/` | enemies | 128x128 ea. | 128x128 (7 frames) | `Monsters/owl` | Individual frames matching owl_death_strip.png |
| `enemies/owl/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/owl` | Individual frames matching owl_hit_strip.png |
| `enemies/owl/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/owl` | Individual frames matching owl_idle_strip.png |
| `enemies/owl/move/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/owl` | Individual frames matching owl_move_strip.png |
| `enemies/rat/rat_sheet.png` | enemies | 768x640 | 128x128 (27 frames) | `Monsters/rat` | Combined sprite sheet matching rat_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/rat/rat_attack_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/rat` | Horizontal strip for rat attack |
| `enemies/rat/rat_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/rat` | Horizontal strip for rat death |
| `enemies/rat/rat_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/rat` | Horizontal strip for rat hit |
| `enemies/rat/rat_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/rat` | Horizontal strip for rat idle |
| `enemies/rat/rat_move_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/rat` | Horizontal strip for rat move |
| `enemies/rat/attack/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/rat` | Individual frames matching rat_attack_strip.png |
| `enemies/rat/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/rat` | Individual frames matching rat_death_strip.png |
| `enemies/rat/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/rat` | Individual frames matching rat_hit_strip.png |
| `enemies/rat/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/rat` | Individual frames matching rat_idle_strip.png |
| `enemies/rat/move/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/rat` | Individual frames matching rat_move_strip.png |
| `enemies/sandworm/sandworm_sheet.png` | enemies | 1024x640 | 128x128 (29 frames) | `Monsters/sandworm` | Combined sprite sheet matching sandworm_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/sandworm/sandworm_attack_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/sandworm` | Horizontal strip for sandworm attack |
| `enemies/sandworm/sandworm_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/sandworm` | Horizontal strip for sandworm death |
| `enemies/sandworm/sandworm_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/sandworm` | Horizontal strip for sandworm hit |
| `enemies/sandworm/sandworm_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/sandworm` | Horizontal strip for sandworm idle |
| `enemies/sandworm/sandworm_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/sandworm` | Horizontal strip for sandworm move |
| `enemies/sandworm/attack/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/sandworm` | Individual frames matching sandworm_attack_strip.png |
| `enemies/sandworm/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/sandworm` | Individual frames matching sandworm_death_strip.png |
| `enemies/sandworm/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/sandworm` | Individual frames matching sandworm_hit_strip.png |
| `enemies/sandworm/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/sandworm` | Individual frames matching sandworm_idle_strip.png |
| `enemies/sandworm/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/sandworm` | Individual frames matching sandworm_move_strip.png |
| `enemies/scorpion/scorpion_sheet.png` | enemies | 1024x640 | 128x128 (29 frames) | `Monsters/scorpion` | Combined sprite sheet matching scorpion_sheet.json (5 rows: idle/move/attack/hit/death) |
| `enemies/scorpion/scorpion_attack_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/scorpion` | Horizontal strip for scorpion attack |
| `enemies/scorpion/scorpion_death_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/scorpion` | Horizontal strip for scorpion death |
| `enemies/scorpion/scorpion_hit_strip.png` | enemies | 384x128 | 128x128 (3 frames) | `Monsters/scorpion` | Horizontal strip for scorpion hit |
| `enemies/scorpion/scorpion_idle_strip.png` | enemies | 768x128 | 128x128 (6 frames) | `Monsters/scorpion` | Horizontal strip for scorpion idle |
| `enemies/scorpion/scorpion_move_strip.png` | enemies | 1024x128 | 128x128 (8 frames) | `Monsters/scorpion` | Horizontal strip for scorpion move |
| `enemies/scorpion/attack/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/scorpion` | Individual frames matching scorpion_attack_strip.png |
| `enemies/scorpion/death/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/scorpion` | Individual frames matching scorpion_death_strip.png |
| `enemies/scorpion/hit/` | enemies | 128x128 ea. | 128x128 (3 frames) | `Monsters/scorpion` | Individual frames matching scorpion_hit_strip.png |
| `enemies/scorpion/idle/` | enemies | 128x128 ea. | 128x128 (6 frames) | `Monsters/scorpion` | Individual frames matching scorpion_idle_strip.png |
| `enemies/scorpion/move/` | enemies | 128x128 ea. | 128x128 (8 frames) | `Monsters/scorpion` | Individual frames matching scorpion_move_strip.png |
| `tilesets/grass_inside_32x32.png` | tilesets | 352x160 | 32x32 (11x5 grid, 47 filled) | `Tilesets/Grass` | 47-tile blob autotile terrain sheet (8 empty cells in 11x5 grid) |
| `tilesets/grass_outside_32x32.png` | tilesets | 352x160 | 32x32 (11x5 grid, 47 filled) | `Tilesets/Grass` | 47-tile blob autotile terrain sheet (8 empty cells in 11x5 grid) |
| `props/grass_tree_01.png` | props | 64x96 | 64x96 (single prop) | `Tilesets/Grass` | Split cleanly at x=64 from Trees.png (left tree, bottom-aligned) |
| `props/grass_tree_02.png` | props | 64x96 | 64x96 (single prop) | `Tilesets/Grass` | Split cleanly at x=64 from Trees.png (right tree, bottom-aligned) |
| `ui/medieval_ui_sheet_16x16.png` | ui | 256x128 | 16x16 base grid (16x8 cells, multi-cell widgets) | `UI Elements` | Source typo 'Mediavel' normalized to 'medieval'; see UI Atlas Cell Map below |
| `items/armor*.png` | items | 48x48 ea. | 48x48 (5 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/arrow*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/bone*.png` | items | 48x48 ea. | 48x48 (1 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/book*.png` | items | 48x48 ea. | 48x48 (42 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/boots*.png` | items | 48x48 ea. | 48x48 (5 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/bow*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/candle*.png` | items | 48x48 ea. | 48x48 (2 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/candy*.png` | items | 48x48 ea. | 48x48 (14 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/coin*.png` | items | 48x48 ea. | 48x48 (25 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/cookie*.png` | items | 48x48 ea. | 48x48 (1 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/cotton*.png` | items | 48x48 ea. | 48x48 (1 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/crystal*.png` | items | 48x48 ea. | 48x48 (10 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/cup*.png` | items | 48x48 ea. | 48x48 (4 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/fish*.png` | items | 48x48 ea. | 48x48 (5 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/flower*.png` | items | 48x48 ea. | 48x48 (2 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/fruit*.png` | items | 48x48 ea. | 48x48 (2 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/gem*.png` | items | 48x48 ea. | 48x48 (10 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/gift*.png` | items | 48x48 ea. | 48x48 (6 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/giftopen*.png` | items | 48x48 ea. | 48x48 (6 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/gloves*.png` | items | 48x48 ea. | 48x48 (5 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/hat*.png` | items | 48x48 ea. | 48x48 (6 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/helmet*.png` | items | 48x48 ea. | 48x48 (10 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/ingot*.png` | items | 48x48 ea. | 48x48 (5 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/key*.png` | items | 48x48 ea. | 48x48 (10 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/leaf*.png` | items | 48x48 ea. | 48x48 (1 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/necklace*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/pearl*.png` | items | 48x48 ea. | 48x48 (5 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/plank*.png` | items | 48x48 ea. | 48x48 (1 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/potion*.png` | items | 48x48 ea. | 48x48 (24 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/ring*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/scroll*.png` | items | 48x48 ea. | 48x48 (8 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/shard*.png` | items | 48x48 ea. | 48x48 (10 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/shield*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/skull*.png` | items | 48x48 ea. | 48x48 (2 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/spellbook*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/staff*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/stoneblock*.png` | items | 48x48 ea. | 48x48 (1 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/sword*.png` | items | 48x48 ea. | 48x48 (15 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |
| `items/wood*.png` | items | 48x48 ea. | 48x48 (1 icons) | `UI Elements/itemicons` | 16x16 logical pixel art pre-scaled 3x by source pack (kept at native 48x48) |

## Item Icons Index (`items/`, 350 icons, all 48×48 RGBA)

- **`armor`** (5): `armor_01a.png`, `armor_01b.png`, `armor_01c.png`, `armor_01d.png`, `armor_01e.png`
- **`arrow`** (15): `arrow_01a.png`, `arrow_01b.png`, `arrow_01c.png`, `arrow_01d.png`, `arrow_01e.png`, `arrow_02a.png`, `arrow_02b.png`, `arrow_02c.png`, `arrow_02d.png`, `arrow_02e.png`, `arrow_03a.png`, `arrow_03b.png`, `arrow_03c.png`, `arrow_03d.png`, `arrow_03e.png`
- **`bone`** (1): `bone_01a.png`
- **`book`** (42): `book_01a.png`, `book_01b.png`, `book_01c.png`, `book_01d.png`, `book_01e.png`, `book_01f.png`, `book_01g.png`, `book_02a.png`, `book_02b.png`, `book_02c.png`, `book_02d.png`, `book_02e.png`, `book_02f.png`, `book_02g.png`, `book_03a.png`, `book_03b.png`, `book_03c.png`, `book_03d.png`, `book_03e.png`, `book_03f.png`, `book_03g.png`, `book_04a.png`, `book_04b.png`, `book_04c.png`, `book_04d.png`, `book_04e.png`, `book_04f.png`, `book_04g.png`, `book_05a.png`, `book_05b.png`, `book_05c.png`, `book_05d.png`, `book_05e.png`, `book_05f.png`, `book_05g.png`, `book_06a.png`, `book_06b.png`, `book_06c.png`, `book_06d.png`, `book_06e.png`, `book_06f.png`, `book_06g.png`
- **`boots`** (5): `boots_01a.png`, `boots_01b.png`, `boots_01c.png`, `boots_01d.png`, `boots_01e.png`
- **`bow`** (15): `bow_01a.png`, `bow_01b.png`, `bow_01c.png`, `bow_01d.png`, `bow_01e.png`, `bow_02a.png`, `bow_02b.png`, `bow_02c.png`, `bow_02d.png`, `bow_02e.png`, `bow_03a.png`, `bow_03b.png`, `bow_03c.png`, `bow_03d.png`, `bow_03e.png`
- **`candle`** (2): `candle_01a.png`, `candle_01b.png`
- **`candy`** (14): `candy_01a.png`, `candy_01b.png`, `candy_01c.png`, `candy_01d.png`, `candy_01e.png`, `candy_01f.png`, `candy_01g.png`, `candy_02a.png`, `candy_02b.png`, `candy_02c.png`, `candy_02d.png`, `candy_02e.png`, `candy_02f.png`, `candy_02g.png`
- **`coin`** (25): `coin_01a.png`, `coin_01b.png`, `coin_01c.png`, `coin_01d.png`, `coin_01e.png`, `coin_02a.png`, `coin_02b.png`, `coin_02c.png`, `coin_02d.png`, `coin_02e.png`, `coin_03a.png`, `coin_03b.png`, `coin_03c.png`, `coin_03d.png`, `coin_03e.png`, `coin_04a.png`, `coin_04b.png`, `coin_04c.png`, `coin_04d.png`, `coin_04e.png`, `coin_05a.png`, `coin_05b.png`, `coin_05c.png`, `coin_05d.png`, `coin_05e.png`
- **`cookie`** (1): `cookie_01a.png`
- **`cotton`** (1): `cotton_01a.png`
- **`crystal`** (10): `crystal_01a.png`, `crystal_01b.png`, `crystal_01c.png`, `crystal_01d.png`, `crystal_01e.png`, `crystal_01f.png`, `crystal_01g.png`, `crystal_01h.png`, `crystal_01i.png`, `crystal_01j.png`
- **`cup`** (4): `cup_01a.png`, `cup_01b.png`, `cup_02a.png`, `cup_02b.png`
- **`fish`** (5): `fish_01a.png`, `fish_01b.png`, `fish_01c.png`, `fish_01d.png`, `fish_01e.png`
- **`flower`** (2): `flower_01a.png`, `flower_02a.png`
- **`fruit`** (2): `fruit_01a.png`, `fruit_01b.png`
- **`gem`** (10): `gem_01a.png`, `gem_01b.png`, `gem_01c.png`, `gem_01d.png`, `gem_01e.png`, `gem_01f.png`, `gem_01g.png`, `gem_01h.png`, `gem_01i.png`, `gem_01j.png`
- **`gift`** (6): `gift_01a.png`, `gift_01b.png`, `gift_01c.png`, `gift_01d.png`, `gift_01e.png`, `gift_01f.png`
- **`giftopen`** (6): `giftopen_01a.png`, `giftopen_01b.png`, `giftopen_01c.png`, `giftopen_01d.png`, `giftopen_01e.png`, `giftopen_01f.png`
- **`gloves`** (5): `gloves_01a.png`, `gloves_01b.png`, `gloves_01c.png`, `gloves_01d.png`, `gloves_01e.png`
- **`hat`** (6): `hat_01a.png`, `hat_01b.png`, `hat_01c.png`, `hat_01d.png`, `hat_01e.png`, `hat_01f.png`
- **`helmet`** (10): `helmet_01a.png`, `helmet_01b.png`, `helmet_01c.png`, `helmet_01d.png`, `helmet_01e.png`, `helmet_02a.png`, `helmet_02b.png`, `helmet_02c.png`, `helmet_02d.png`, `helmet_02e.png`
- **`ingot`** (5): `ingot_01a.png`, `ingot_01b.png`, `ingot_01c.png`, `ingot_01d.png`, `ingot_01e.png`
- **`key`** (10): `key_01a.png`, `key_01b.png`, `key_01c.png`, `key_01d.png`, `key_01e.png`, `key_02a.png`, `key_02b.png`, `key_02c.png`, `key_02d.png`, `key_02e.png`
- **`leaf`** (1): `leaf_01a.png`
- **`necklace`** (15): `necklace_01a.png`, `necklace_01b.png`, `necklace_01c.png`, `necklace_01d.png`, `necklace_01e.png`, `necklace_02a.png`, `necklace_02b.png`, `necklace_02c.png`, `necklace_02d.png`, `necklace_02e.png`, `necklace_03a.png`, `necklace_03b.png`, `necklace_03c.png`, `necklace_03d.png`, `necklace_03e.png`
- **`pearl`** (5): `pearl_01a.png`, `pearl_01b.png`, `pearl_01c.png`, `pearl_01d.png`, `pearl_01e.png`
- **`plank`** (1): `plank_01a.png`
- **`potion`** (24): `potion_01a.png`, `potion_01b.png`, `potion_01c.png`, `potion_01d.png`, `potion_01e.png`, `potion_01f.png`, `potion_01g.png`, `potion_01h.png`, `potion_02a.png`, `potion_02b.png`, `potion_02c.png`, `potion_02d.png`, `potion_02e.png`, `potion_02f.png`, `potion_02g.png`, `potion_02h.png`, `potion_03a.png`, `potion_03b.png`, `potion_03c.png`, `potion_03d.png`, `potion_03e.png`, `potion_03f.png`, `potion_03g.png`, `potion_03h.png`
- **`ring`** (15): `ring_01a.png`, `ring_01b.png`, `ring_01c.png`, `ring_01d.png`, `ring_01e.png`, `ring_02a.png`, `ring_02b.png`, `ring_02c.png`, `ring_02d.png`, `ring_02e.png`, `ring_03a.png`, `ring_03b.png`, `ring_03c.png`, `ring_03d.png`, `ring_03e.png`
- **`scroll`** (8): `scroll_01a.png`, `scroll_01b.png`, `scroll_01c.png`, `scroll_01d.png`, `scroll_01e.png`, `scroll_01f.png`, `scroll_01g.png`, `scroll_01h.png`
- **`shard`** (10): `shard_01a.png`, `shard_01b.png`, `shard_01c.png`, `shard_01d.png`, `shard_01e.png`, `shard_01f.png`, `shard_01g.png`, `shard_01h.png`, `shard_01i.png`, `shard_01j.png`
- **`shield`** (15): `shield_01a.png`, `shield_01b.png`, `shield_01c.png`, `shield_01d.png`, `shield_01e.png`, `shield_02a.png`, `shield_02b.png`, `shield_02c.png`, `shield_02d.png`, `shield_02e.png`, `shield_03a.png`, `shield_03b.png`, `shield_03c.png`, `shield_03d.png`, `shield_03e.png`
- **`skull`** (2): `skull_01a.png`, `skull_01b.png`
- **`spellbook`** (15): `spellbook_01a.png`, `spellbook_01b.png`, `spellbook_01c.png`, `spellbook_01d.png`, `spellbook_01e.png`, `spellbook_02a.png`, `spellbook_02b.png`, `spellbook_02c.png`, `spellbook_02d.png`, `spellbook_02e.png`, `spellbook_03a.png`, `spellbook_03b.png`, `spellbook_03c.png`, `spellbook_03d.png`, `spellbook_03e.png`
- **`staff`** (15): `staff_01a.png`, `staff_01b.png`, `staff_01c.png`, `staff_01d.png`, `staff_01e.png`, `staff_02a.png`, `staff_02b.png`, `staff_02c.png`, `staff_02d.png`, `staff_02e.png`, `staff_03a.png`, `staff_03b.png`, `staff_03c.png`, `staff_03d.png`, `staff_03e.png`
- **`stoneblock`** (1): `stoneblock_01a.png`
- **`sword`** (15): `sword_01a.png`, `sword_01b.png`, `sword_01c.png`, `sword_01d.png`, `sword_01e.png`, `sword_02a.png`, `sword_02b.png`, `sword_02c.png`, `sword_02d.png`, `sword_02e.png`, `sword_03a.png`, `sword_03b.png`, `sword_03c.png`, `sword_03d.png`, `sword_03e.png`
- **`wood`** (1): `wood_01a.png`
