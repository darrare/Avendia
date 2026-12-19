# Project Instructions & Engineering Rules (`CLAUDE.md`)

## 1. Project Identity & Core Specifications
You are building **Avendia: Trial of Heroes**, a 2D side-scrolling action-RPG platformer (*MapleStory* movement/combat feel) blended with semi-idle multi-character roster management (*IdleOn* progression) in **Godot 4.8 (GDScript)**.

* **Source of Truth**: Always consult `docs/MASTER_SPEC.md` for engine architecture, formulas, and guardrails.
* **Incremental Build Plan**: Follow `docs/PHASED_PROMPTS.md` strictly **one phase at a time**. Do not implement features from later phases or `../Future/FUTURE_EXPANSION.md` unless explicitly requested.
* **Current Build Status**: Phases **1, 2A, 2B, 3, and 4A** are implemented (movement sandbox, Warrior & Mage classes, 12-node skill trees, gear/affixes/storage/anvil/masterwork/salvage, roster & JSON save persistence). Next pending phase: **4B** (`GameClock.gd` offline gains + Auto-AI).
* **Modular Content Files**:
  * `docs/CONTENT_CLASSES.md` — Warrior & Mage definitions, abilities, 12-node skill trees, and resource notes.
  * `docs/CONTENT_ITEMS_AFFIXES.md` — 10-slot equipment, bell-curve drops, affixes, Auto-Potion Belt, Masterworking, and JSON models.
  * `docs/CONTENT_ZONE1.md` — Zone 1: Greenhollow Meadows (Greenhollow Village, Maps 1–5, Cauldrons, Quests, and Core Boss Sylvanus).
  * `../Future/FUTURE_EXPANSION.md` — Post-vertical-slice roadmap stored **outside** `avendia/` (do not implement during Phases 1–5).

---

## 2. Strict GDScript & Godot 4 Coding Standards
1. **100% Static Typing**:
   * Declare `class_name` on all reusable scripts, data definitions, and runtime models.
   * Explicitly type every variable (`var speed: float = 300.0`), parameter (`amount: int`), return type (`-> void`, `-> Dictionary`, `-> bool`), and typed dictionary (`Dictionary[StringName, float]`, `Dictionary[StringName, int]`). Never use untyped `:=` on Dictionaries or JSON-parsed variants without explicit casting. `project.godot` enables strict `untyped_declaration` and `unsafe_*` warnings.
2. **Strict Folder Architecture**:
   * `res://autoloads/` — Singletons (`AccountManager.gd`, `CombatCalculator.gd`, `SaveManager.gd`; `GameClock.gd` planned in Phase 4B).
   * `res://data/defs/` — Immutable static `Resource` templates (`ClassJobDef`, `SkillDef`, `SkillNodeDef`, `ItemDef`, `AffixDef`, `PotionDef`, `MaterialDef`; `EnemyDef`, `MapDef`, `QuestDef` planned in Phase 5).
   * `res://data/models/` — Mutable runtime `RefCounted` models (`AccountData`, `AccountSaveData`, `CharacterData`, `CoreStats`, `ItemInstance`, `MaterialStorage`, `PotionBeltSlot`, `RosterData`, `SharedBag`, `SpecLoadout`).
   * `res://entities/` — Gameplay scenes (`player/`, `enemies/`, `bosses/`, `drops/`, `effects/`, `nodes/`, `world/`).
   * `res://systems/` — Core logic systems (`ai_workflow/`, `combat/`, `core/`, `crafting/`, `items/`, `offline_gains/`, `progression/`, `town_facilities/`).
   * `res://ui/` — Interface scenes (`hud/`, `inventory/`, `roster/`, `skill_tree/`, `world_map/`, `quest_log/`).
   * Never place loose gameplay scripts in the `res://` root.
3. **Immutable `.tres` Resources vs. Mutable JSON Models**:
   * Never modify `.tres` resources loaded from `res://data/defs/` at runtime.
   * Godot's `JSON.stringify()` cannot serialize `RefCounted` objects directly. Every runtime model in `res://data/models/` **must implement `to_dict() -> Dictionary` and `static func from_dict(data: Dictionary)`**.
4. **Visual / Logic Separation (Graybox First)**:
   * Every entity scene (`Player`, enemies, bosses, gather nodes, drops) must isolate all visual nodes inside a dedicated child `Visuals` node (`Node2D` containing `Polygon2D` / `ColorRect` placeholders).
   * Never put rendering logic or `_draw()` calls on gameplay root nodes so sprites can be swapped in later without modifying physics or combat scripts.

---

## 3. Core Gameplay & Platformer Guardrails
* **Resolution & Scaling**: Base viewport is **`1920x1080` Landscape** with `stretch/mode = "canvas_items"` and `stretch/aspect = "expand"`.
* **Platformer Physics**:
  * One-way platforms use dedicated collision layers/masks; solid world floors must **never** be marked as one-way.
  * Platform drop-through (`Down + Jump`) must offset `position.y += 2.0` and disable the one-way platform collision mask bit for `0.15s`.
* **Clean 2-Line Universal Stats (`CombatCalculator.gd`)**:
  * `STR`: Physical Damage & Armor % + Gathering Yield %
  * `DEX`: Attack/Cast Speed % + Gathering Speed %
  * `INT`: Magical Damage & Crit Chance % + Rare Drop Chance %
  * `WIS`: Resource Regen & Haste % + Bonus Gather Proc %
  * `VIT`: Pure Max HP
  * Combine Armor, Magic Res, Haste, and Damage Reduction multiplicatively: `1.0 - (1.0 - a) * (1.0 - b)`.
  * Crit Chance above `100%` rolls for a **Mega-Crit** (`+100%` flat Crit Damage bonus).
* **Mobile-Ready Controls**:
  * Route all actions through `InputMap`.
  * Touch controls must use `TouchScreenButton` (not `Control` Buttons) with minimum `96x96 px` hitboxes at `1920x1080`, include a PC debug visibility toggle, and auto-hide when Auto Mode is enabled.

---

## 4. Workflow & Verification Protocol
Before finishing any implementation phase:
1. List all created and modified files with their exact `res://` paths.
2. Confirm zero GDScript type warnings, missing references, or circular `class_name` dependencies.
3. Provide a brief 3–5 bullet verification guide explaining how to test the newly built phase inside the Godot editor.

## 5. Asset Pipeline Rule
- `ORGANIZED_ASSETS/` is a **read-only, pre-normalized raw asset library** ignored by Godot (`.gdignore`). Read `ORGANIZED_ASSETS/ASSETS_GUIDE.md` before writing scene, texture, tileset, animation, or sprite-slicing code. Never reference `ORGANIZED_ASSETS/` paths in `.tscn` or `.tres` files.
- Whenever selecting an asset to use in the game, **copy** only the required image file(s) into `res://assets/<category>/` (`backgrounds/`, `tilesets/`, `props/`, `characters/`, `enemies/`, `icons/`, `ui/`, `vfx/`) first, then reference the `res://assets/` path. Set `TEXTURE_FILTER_NEAREST` on all imported pixel art.
- Before inspecting large image folders, check `ORGANIZED_ASSETS/ASSETS_GUIDE.md` or list filenames via script rather than opening every image visually so context stays lightweight.
- **Folder layout & key quirks (`ORGANIZED_ASSETS/`, 1,002 files)**:
  - `backgrounds/` — `sky.png`, `clouds.png`, `grass_mountains.png`, `rock_mountains.png` (all `320x320` RGBA).
  - `tilesets/` — `grass_inside_32x32.png`, `grass_outside_32x32.png` (`352x160`, 11×5 grid, 47-tile blob autotile).
  - `props/` — `grass_tree_01.png`, `grass_tree_02.png` (`64x96` RGBA each, already split from the original sheet).
  - `characters/{knight,mage}/` — root preview (`knight.png` / `mage.png`, `128x128`) + animation subfolders (`128x128` frames, **except `death/`** which is `256x256`—adjust pivot/origin accordingly).
    - `knight/attack/` is already normalized to `attack0..attack3` (4 frames); `mage/attack_extra/` is 0-indexed (`0..6`). Sort numerically and zero-pad on copy to `res://assets/characters/` if needed for Godot import ordering.
  - `vfx/` — `mage_fire/` (`32x32`, 9 frames projectile) and `mage_fire_extra/` (`128x128`, 9 frames burst), already extracted from Mage.
  - `enemies/<name>/` — 12 packs (`cactus`, `crab`, `cyclops`, `fire_imp`, `frog`, `haunted_sword`, `mimic`, `mole`, `owl`, `rat`, `sandworm`, `scorpion`). Each ships as `<name>_sheet.png` + `.json` (TexturePacker atlas), horizontal strips `<name>_<anim>_strip.png` (`128x128` frames, `hframes = width / 128`), and individual frames. Prefer horizontal strips or atlas JSON.
  - `ui/medieval_ui_sheet_16x16.png` (`256x128`, 16×8 grid of `16x16` base cells with multi-cell widgets; use the **UI Atlas Cell Map** in `ASSETS_GUIDE.md` rather than uniform 1×1 slicing).
  - `items/` — 350 icons, all `48x48` RGBA (16×16 logical art pre-scaled 3×), filenames already normalized (e.g., `bone_01a.png`, `bow_01c.png`, `bow_02c.png`, `staff_02a.png`). Filter by prefix in `ASSETS_GUIDE.md` first; visually inspect only shortlisted candidates.
  - No UI mockup image currently exists in the repository; ask the user before relying on an external mockup target.
- **Stand-in selection**: When a requested entity/item has no exact filename match (e.g., Zone 1 enemies in `docs/CONTENT_ZONE1.md`), pick the closest thematic stand-in from `ORGANIZED_ASSETS/`, copy it to `res://assets/<category>/`, and note the substitution in your summary.
- **Reporting**: Whenever copying assets, briefly list `source -> res://assets/...` paths, dimensions/`hframes`, any stand-in used, and scale/offset adjustments (e.g., `256x256` death frames).
