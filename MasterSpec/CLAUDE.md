# Project Instructions & Engineering Rules (`CLAUDE.md`)

## 1. Project Identity & Source of Truth
You are building **Avendia: Trial of Heroes**, a 2D side-scrolling action-RPG platformer (*MapleStory* movement/combat feel) blended with semi-idle multi-character roster management (*IdleOn* progression) in **Godot 4.8 (GDScript)**.

* **Master Spec Router**: Read [`Docs/master_spec.md`](Docs/master_spec.md) first. It routes you to every canonical class, zone, ID registry, and gameplay feature spec. Docs are the definition of the game; update the defining doc alongside code when a design changes.
* **Graybox-First Rule**: Keep the project **100% graybox-first** until all gameplay loops are complete. Use `Polygon2D` / `ColorRect` placeholders inside each scene's `Visuals` node. Do not add art passes or asset-slicing code.
* **Persistence**: Local JSON save (`save_data.json`, **`SAVE_VERSION = 4`**).

## 2. Strict GDScript & Godot 4.8 Standards
1. **100% Static Typing**:
   * Declare `class_name` on all reusable scripts, data definitions, and runtime models.
   * Explicitly type every variable (`var speed: float = 300.0`), parameter (`amount: int`), return type (`-> void`, `-> Dictionary`, `-> bool`), and typed dictionary (`Dictionary[StringName, float]`, `Dictionary[StringName, int]`).
   * Never use untyped `:=` on Dictionaries or JSON-parsed variants without explicit casting. `project.godot` enforces strict `untyped_declaration` and `unsafe_*` warnings.
2. **Strict Folder Architecture**:
   * `res://autoloads/` — Singletons (`AccountManager.gd`, `CombatCalculator.gd`, `SaveManager.gd`, `GameClock.gd`).
   * `res://data/defs/` — Immutable static `Resource` templates (single source of truth for numerical item/mob/node/quest tables).
   * `res://data/models/` — Mutable runtime `RefCounted` models (`AccountData`, `AccountSaveData`, `CharacterData`, `CoreStats`, `ItemInstance`, `ItemBag`, `MaterialStorage`, `PotionBeltSlot`, `RosterData`, `SpecLoadout`, etc.).
   * `res://entities/` — Gameplay scenes (`player/`, `enemies/`, `bosses/`, `drops/`, `effects/`, `nodes/`, `world/`).
   * `res://systems/` — Pure logic rules (`ai_workflow/`, `combat/`, `core/`, `crafting/`, `items/`, `offline_gains/`, `progression/`, `town_facilities/`).
   * `res://ui/` — Interface scenes (`hud/`, `inventory/`, `roster/`, `skill_tree/`, `world_map/`, `quest_log/`, `quest/`, `town/`).
   * `res://maps/` — Persistent `game_world.tscn` and generated zone maps (`maps/zone0/`, `maps/zone1/`).
   * `res://tools/` — Content and map generators (`gen_zone1_maps.py`, `gen_zone1_content.py`).
   * Never place loose gameplay scripts in the `res://` root.
3. **Immutable `.tres` Resources vs. Mutable JSON Models**:
   * Never mutate `.tres` resources loaded from `res://data/defs/` at runtime.
   * Every runtime model in `res://data/models/` **must implement `to_dict() -> Dictionary` and `static func from_dict(data: Dictionary)`** using `SerializationUtil` helpers.
4. **Visual / Logic Separation (`Visuals` Node)**:
   * Every entity scene (`Player`, enemies, bosses, NPCs, gather nodes, drops) must isolate all visual nodes inside a dedicated child `Visuals` node (`Node2D` containing `Polygon2D` / `ColorRect` placeholders).
   * Never put rendering logic or `_draw()` calls on gameplay root nodes.

## 3. Core Gameplay & Input Guardrails
* **Resolution & Scaling**: Base viewport is **`1920x1080` Landscape** (`stretch/mode = "canvas_items"`, `stretch/aspect = "expand"`).
* **Platformer Physics**:
  * One-way platforms use dedicated collision layers/masks; solid world floors must **never** be marked as one-way.
  * Drop-through (`Down + Jump`) offsets `position.y += 2.0` and disables the one-way platform collision mask bit for `0.15s`.
* **Core Economy & Combat Invariants**:
  * All damage scales off **`ATK`** (never raw attributes directly).
  * Per-character `ItemBag` (`48` slots, `50` base stack limit) & gold; `AccountData.bag`/`gold` are proxies for the active character.
  * Account Bank (`AccountData.bank`, `96` slots, **unlimited stack size**, `bank_gold`) mirrors `ItemBag` Sort & Lock; materials live in static, always-sorted, unlimited `MaterialStorage`.
  * **Crafting Bench** (creation, Catalysts, upgrades) and **Anvil** (Masterworking, Gems, Salvage) are separate town stations.
  * Auto Mode always starts off; only attacks from the target's platform; character hotkeys are removed.
  * Loot flies to the player before collection; gear drops are filtered to the character's class; Multi-Kill is silent and uses `DerivedStats.power_rating`.
* **Mobile-Ready Controls**:
  * Route all actions through `InputMap`.
  * Touch controls use `TouchScreenButton` (not `Control` Buttons) with minimum `96x96 px` hitboxes at `1920x1080`, include a PC debug toggle, and auto-hide when Auto Mode is enabled.

## 4. Verification Protocol
Before finishing any implementation task:
1. List all created and modified files with their exact `res://` paths.
2. Confirm zero GDScript type warnings, missing references, or circular `class_name` dependencies.
3. Provide a brief 3–5 bullet verification guide explaining how to test the changes in the Godot editor.
