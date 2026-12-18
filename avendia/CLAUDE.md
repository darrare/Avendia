# Project Instructions & Engineering Rules (`CLAUDE.md`)

## 1. Project Identity & Core Specifications
You are building **Avendia: Trial of Heroes**, a 2D side-scrolling action-RPG platformer (*MapleStory* movement/combat feel) blended with semi-idle multi-character roster management (*IdleOn* progression) in **Godot 4.x (GDScript)**.

* **Source of Truth**: Always consult `docs/MASTER_SPEC.md` for engine architecture, formulas, and guardrails.
* **Incremental Build Plan**: Follow `docs/PHASED_PROMPTS.md` strictly **one phase at a time**. Do not implement features from later phases or `FUTURE_EXPANSION.md` unless explicitly requested.
* **Modular Content Files**:
  * `docs/CONTENT_CLASSES.md` — Warrior & Mage definitions, abilities, 12-node skill trees, and `.tres` schemas.
  * `docs/CONTENT_ITEMS_AFFIXES.md` — 10-slot equipment, bell-curve drops, affixes, Auto-Potion Belt, Masterworking, and JSON models.
  * `docs/CONTENT_ZONE1.md` — Zone 1: Greenhollow Meadows (Greenhollow Village, Maps 1–5, Cauldrons, Quests, and Core Boss Sylvanus).

---

## 2. Strict GDScript & Godot 4 Coding Standards
1. **100% Static Typing**:
   * Declare `class_name` on all reusable scripts, data definitions, and runtime models.
   * Explicitly type every variable (`var speed: float = 300.0`), parameter (`amount: int`), and return type (`-> void`, `-> Dictionary`, `-> bool`). Never use untyped `:=` on Dictionaries or JSON-parsed variants without explicit casting.
2. **Strict Folder Architecture**:
   * `res://autoloads/` — Singletons (`AccountManager.gd`, `CombatCalculator.gd`, `GameClock.gd`, `SaveManager.gd`).
   * `res://data/defs/` — Immutable static `Resource` templates (`ClassJobDef`, `SkillDef`, `SkillNodeDef`, `ItemDef`, `AffixDef`, `PotionDef`, `EnemyDef`, `MapDef`, `QuestDef`).
   * `res://data/models/` — Mutable runtime `RefCounted` models (`ItemInstance`, `CharacterData`, `AccountSaveData`).
   * `res://entities/` — Gameplay scenes (`player/`, `enemies/`, `bosses/`, `drops/`, `nodes/`).
   * `res://systems/` — Core logic systems (`ai_workflow/`, `crafting/`, `offline_gains/`, `town_facilities/`).
   * `res://ui/` — Interface scenes (`hud/`, `inventory/`, `skill_tree/`, `world_map/`, `quest_log/`).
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
- `docs/referenceAssets/` is a **read-only raw asset library** ignored by Godot. Never reference `docs/referenceAssets/` paths in `.tscn` or `.tres` files.
- Whenever selecting an asset to use in the game, **copy** only the required image file(s) into `res://assets/<category>/` (`ui/`, `tilesets/`, `characters/`, `enemies/`, `icons/`, `etc/`) first, then reference the `res://assets/` path.
- Before inspecting large image folders, list filenames/dimensions via script rather than opening every image visually so context stays lightweight.