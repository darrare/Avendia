> **Summary:** Master architecture document and router table for **Avendia: Trial of Heroes**; read this first to locate canonical specs and understand global combat math, save versioning, and core invariants.
> **Code Touchpoints:** `res://autoloads/`, `res://data/defs/`, `res://data/models/`, `res://entities/`, `res://systems/`, `res://ui/`, `res://maps/game_world.tscn`

# Master Game Design & Technical Specification

*These docs are the canonical definition of the game. When testing drives a design change, update the defining doc alongside the code.*

## 1. Specification Router Table
Never duplicate formulas, drop rates, crafting costs, or quest data across docs. Use the canonical file below for each domain:

| Document | Scope & When to Read |
| :--- | :--- |
| [`CLAUDE.md`](../CLAUDE.md) | Engineering rules, Godot 4.8 strict typing, `Visuals` isolation, verification protocol. |
| [`Docs/master_spec.md`](master_spec.md) | **This file** — Architecture, universal stats, combat math, save invariants, and routing. |
| [`Docs/data_ids.md`](data_ids.md) | Canonical ID registry, `MaterialStorage` sort order, potions, and `UnlockFlags`. |
| [`Docs/Classes/class_rules.md`](Classes/class_rules.md) | Shared class rules, `3` Job Web tabs, `10` skills / `5` hotbar slots, `ATK` scaling, tooltips, and `.tres` schemas. |
| [`Docs/Classes/warrior.md`](Classes/warrior.md) | Warrior (`class_warrior`) Rage resource, 1st Job abilities, and 44-node 1st Job Web (`tree_warrior_t1`). |
| [`Docs/Classes/mage.md`](Classes/mage.md) | Mage (`class_mage`) Mana resource, 1st Job abilities, and 44-node 1st Job Web (`tree_mage_t1`). |
| [`Docs/Zones/zone_0.md`](Zones/zone_0.md) | Zone 0 Trial Grounds: one-time account-wide 5-map tutorial & Elite mini-boss leading to Greenhollow Village. |
| [`Docs/Zones/zone_1.md`](Zones/zone_1.md) | Zone 1 Greenhollow Meadows: town-first 15-map branching tree, single-map nodes, overlapping mobs, mini-bosses, monolith, and Sylvanus. |
| [`Docs/GameplayFeatures/items_and_loot.md`](GameplayFeatures/items_and_loot.md) | 10-slot paper-doll, Effective DMG/DEF comparison, ~10 items/slot, per-mob loot tables, character Drop Rarity formula, and Z1 gear. |
| [`Docs/GameplayFeatures/affixes.md`](GameplayFeatures/affixes.md) | `LINEAR` vs. `TEMPO` scaling, Bucket A/B/C standard affixes (`FIRST_STRIKE_DMG`), and 8 drop-only Legendary Efficiency affixes. |
| [`Docs/GameplayFeatures/catalysts.md`](GameplayFeatures/catalysts.md) | 5-tier Monster Catalysts (`10 -> 100,000` synthesis), Zone 1 catalyst families, and Catalyst slot rules. |
| [`Docs/GameplayFeatures/crafting_bench.md`](GameplayFeatures/crafting_bench.md) | Crafting Bench town station, exponential bench upgrades (floor/ceiling/slots/rarity/efficiency), Craftsmanship Mastery, and recipes. |
| [`Docs/GameplayFeatures/anvil.md`](GameplayFeatures/anvil.md) | Anvil town station (drag-and-drop modification): Masterworking (`+1–+20`), Gem Socketing, Salvage, Quick-Salvage, and Auto-Salvage. |
| [`Docs/GameplayFeatures/cauldron.md`](GameplayFeatures/cauldron.md) | Greenhollow Brewing Cauldrons (`10` bays), Alchemy Mastery (`Lv. 1–25+`), Rank `1,000` upgrades, potions, transmutation, and gather tutorial. |
| [`Docs/GameplayFeatures/cross_system_features.md`](GameplayFeatures/cross_system_features.md) | Shared cross-station rules: Boss Augments, Ground Loot Filter & Field Auto-Salvage, Partial Ground Stacks, `60s` Catch-Up Banner, `★` max-rolls, and Rank `1–1,000` upgrade framework. |
| [`Docs/GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) | Per-character `ItemBag`/gold, Account Bank, stack limits (`50` base), Sort & Lock, static Material Storage, Potion Belt, and flat Healing Draughts. |
| [`Docs/GameplayFeatures/quests.md`](GameplayFeatures/quests.md) | Quest mechanics, 3-color scopes (Orange / Yellow / Blue), organic NPC `!`/`?` discovery, and tutorial/UX hooks. |
| [`Docs/GameplayFeatures/bestiary_monolith.md`](GameplayFeatures/bestiary_monolith.md) | Account-wide Bestiary Monolith kill tiers, `Tier 1–10` exponential Boss scaling, and Monolith Point account buffs. |
| [`Docs/GameplayFeatures/world_secrets.md`](GameplayFeatures/world_secrets.md) | 24-hour Jump Quest parkour chests, single-tap bonus gather nodes (e.g., Rich Copper Vein), and hidden zone secrets. |
| [`Docs/GameplayFeatures/roster_and_idle.md`](GameplayFeatures/roster_and_idle.md) | Roster slots (`8` total via level milestones), Quick-Swap bar, Rule-Evaluator Auto-AI, click-to-walk, `GameClock`, and Loot Fountain. |

---

## 2. Project Overview & Tech Stack
* **Title:** Avendia: Trial of Heroes
* **Engine & Language:** Godot 4.8, strictly typed **GDScript** (`100%` static typing; no untyped `:=` on Dictionaries or JSON).
* **Viewport:** Steam & Mobile, **Landscape (`1920x1080`)**, `canvas_items` stretch mode, `expand` aspect ratio.
* **Genre:** 2D side-scrolling action-RPG platformer (*MapleStory* movement/combat feel) blended with semi-idle multi-character roster management (*IdleOn* progression).
* **Scope:** **100% graybox-first** until all gameplay loops are complete. **No hard level cap** — **`Lv. 60`** is the recommended level when players finish the 4 available zones (`3` Job Web Tabs: `Lv. 1–20`, `21–40`, `41–60`), and characters may keep leveling beyond `60` (e.g., unlocking Roster Slot 8 at `Lv. 70`). Single-player core with local JSON persistence (`save_data.json`, **`SAVE_VERSION = 4`**). Core state stays decoupled from UI/rendering so async social integrations can plug in later.

---

## 3. Core Gameplay Loop: The Efficiency Pyramid
1. **Manual Play (`100%` Efficiency):** Snappy jump arcs, double/flash-jump, one-way drop-through (`Down + Jump` via `position.y += 2.0` + `0.15s` mask timer), ladders/ropes, click-to-walk (`Interactable` + `InteractWalker` using `AutoNavigator`), and generous hitboxes.
2. **Auto-Combat / Auto-Gather Mode (`~75%` Efficiency):** Rule-Evaluator AI (`Condition -> Action`). **Always starts off.** Follows **last-activity focus** (casting skills = Combat; harvesting = Gather). In Combat, Auto only attacks from the target's platform. See [`Docs/GameplayFeatures/roster_and_idle.md`](GameplayFeatures/roster_and_idle.md).
3. **Offline / AFK Gains (`10%` Base Rate):** Per-character UTC timestamps via `GameClock.gd`, `60s` chunked simulation, `24h` base cap, and physical **Loot Fountain** burst on login. See [`Docs/GameplayFeatures/roster_and_idle.md`](GameplayFeatures/roster_and_idle.md).

---

## 4. Universal Core Stats & Combat Math (`CombatCalculator.gd`)
*This section is the single source of truth for universal stats and combat math formulas.*

### Clean 2-Line Universal Core Stats
No hidden class multipliers exist; all archetypes share identical formulas. Every level-up grants **`+3` Core Stat Points** (in addition to `1` Skill Point) that players allocate exclusively into **`STR`, `DEX`, `INT`, `WIS`, or `VIT`** (secondary stats cannot be directly allocated). **Every form of damage in the game scales off `ATK`**, never directly off raw attributes (`STR` increases Physical `ATK`; `INT` increases Magical `ATK`; equipped `WEAPON_ATK` and flat `+ATK` bonuses add directly).

| Stat | Combat Role | Gathering / Utility Role |
| :--- | :--- | :--- |
| **`STR`** | Physical `ATK` & Toughness (`Armor %`) | Gathering Yield % (*farm in bulk*) |
| **`DEX`** | Attack & Cast Speed % | Gathering Speed % (*farm fast*) |
| **`INT`** | Magical `ATK` & Crit Chance % | **Drop Rate %** (*how often items drop & rare gather procs — not Drop Rarity*) |
| **`WIS`** | Resource Regen & Cooldown Speed (`Haste %`) | Bonus Gather Proc % (*double-yield tick*) |
| **`VIT`** | Pure Max HP | — |

### Exact Combat Formulas & Caps
* **Multiplicative Defensive & Tempo Caps:** `Armor`, `Magic Res`, `Haste`, and `Damage Reduction` combine multiplicatively so endgame stats never reach `100%` immunity or `0s` cooldowns:
  $$\text{Combined} = 1.0 - (1.0 - a) \times (1.0 - b)$$
* **Incoming Damage Formula:**
  $$\text{Final Damage} = \max\Big(1,\; \text{Raw Damage} \times (1 - \text{Armor/Res\%}) \times (1 - \text{Damage Reduction\%})\Big)$$
* **Overcrit / Mega-Crit (`>100%` Crit Chance):** Excess Crit Chance above `100%` rolls for a **Mega-Crit**, hard-capped at `200%` total Crit Chance (`clampf(crit_chance - 1.0, 0.0, 1.0)`). A Mega-Crit adds a **flat `+100%`** bonus to the Crit Damage multiplier (e.g., `200%` Crit Damage becomes `300%`).
* **Secondary Stat Buckets:**
  * *Combat:* `CRIT_CHANCE`, `CRIT_DMG`, `HASTE` *(Attack & Cast Speed)*, `COOLDOWN_REDUCTION` *(distinct stat from `HASTE`)*, `BOSS_DMG`, `FIRST_STRIKE_DMG` (`>80%` HP — replaces Execute damage), `AOE_RADIUS`, `RESOURCE_GEN`, `DAMAGE_REDUCTION`, `LIFE_ON_HIT`.
  * *Utility:* `LUCK` (shifts gear roll bell curve upward), `DROP_RATE` (how often items/rare mats drop; scaled by `INT`), `DROP_RARITY` (drives loot rarity weights — from gear/potions/Monolith/bosses, not `INT`), `EXP_GAIN`, `GOLD_FIND`, `MOVE_SPEED`, `JUMP_HEIGHT`.

---

## 5. Core Economy & System Invariants (`SAVE_VERSION = 4`)
* **Per-Character Inventory & Gold:** Each character owns an `ItemBag` (`48` slots, `50` base stack limit) and gold. `AccountData.bag` / `gold` are proxies for the **active** character.
* **Account-Wide Shared Storage:** The **Account Bank** (`AccountData.bank`, `96` slots, **`bank_gold`**, **unlimited stack size**) is accessed via Banker Odell in town. Materials live in the static, always-sorted, unlimited **Material Storage Bank** ([`Docs/GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md)).
* **Quest Color Semantics (3 Colors):** **Orange** (account-wide — mainline progression, town unlocks, and non-mainline account skill-point chains), **Yellow** (per-character one-offs), **Blue** (repeatables). See [`Docs/GameplayFeatures/quests.md`](GameplayFeatures/quests.md).
* **Zone 1 Branching Tree:** `Greenhollow Village → M1–M4 → [North: M5 → M7 → M9 → M11 → M13 → {M14, M15 → Sylvanus} | South: M6 → M8 → M10 → M12 (Ironbark Goliath)]` — branches never merge back together. New accounts complete [`Docs/Zones/zone_0.md`](Zones/zone_0.md) once first.
* **Loot & Combat UX:** Loot flies to the player before collection. Each mob's loot table lists **base items**; **character Drop Rate / Drop Rarity & `LUCK`** determine rarity and stat rolls ([`Docs/GameplayFeatures/items_and_loot.md`](GameplayFeatures/items_and_loot.md)). Multi-Kill is silent and uses `DerivedStats.power_rating`. Character hotkeys are removed. Healing Draughts restore **flat HP** via the belt `HEAL` slot. `F4` opens the debug panel. Death triggers a death popup.
* **Town Crafting Split:** **Crafting Bench** (recipes, Catalyst slots, exponential bench upgrades) and **Anvil** (drag-and-drop Masterworking, Gem Socketing, Salvage) are separate town stations.

---

## 6. World Zones Overview
Each zone features a hub town with independent per-station exponential upgrade ladders (`10 -> 100 -> 1,000 -> 10,000 -> 100,000`). **No dormant gathering nodes exist** — every placed node produces usable base + rare drops immediately:

| Zone | Town & Stations | Gathering Focus (Base + Rare) | Masterwork Tier | Doc |
| :--- | :--- | :--- | :--- | :--- |
| **Zone 0: Trial Grounds** | None (One-Time Tutorial) | Starter Herb, Log & Copper practice | — | [`Docs/Zones/zone_0.md`](Zones/zone_0.md) |
| **Zone 1: Greenhollow Meadows** | Greenhollow Village — Cauldrons, Crafting Bench, Anvil, Monolith | Herbalism (+Nectar), Logging (+Amber Sap), Mining: Copper Ore (+Uncut Gems) | `+5` (`ess_z1_verdant`) | [`Docs/Zones/zone_1.md`](Zones/zone_1.md) |
| **Zone 2: Ironpeak Crags** | Ironpeak — Smelting Furnaces | Mining (Copper Bars + new ores + Rough Gems) | `+10` (`ess_z2_molten`) | *(Future)* |
| **Zone 3: Skywatch Highlands** | Skywatch — Tanning Racks | Hunting (+Pristine Trophies) | `+15` (`ess_z3_sky`) | *(Future)* |
| **Zone 4: The Shattered Reach** | Astral Spire — Runic Looms & Gem Cutters | Arcane Siphoning | `+20` (`ess_z4_astral`) | *(Future)* |

---

## 7. Save & Serialization Guardrails
* **`res://data/defs/` (`.tres`):** Read-only templates loaded at boot (single source of truth for numerical item/mob/node/quest tables). Never mutate at runtime.
* **`res://data/models/` (`RefCounted`):** Every model implements `to_dict() -> Dictionary` and `static func from_dict(data: Dictionary)` via `SerializationUtil`.
* **Save Path & Version:** `save_data.json` managed by `SaveManager.gd`, currently **`SAVE_VERSION = 4`**.
* **Schema Alignment & Old Saves:** `SAVE_VERSION` stays **`4`** while the schema is aligned to [`data_ids.md`](data_ids.md) §4. Every `from_dict()` falls back to defaults for missing keys. Dev saves created before this alignment should be wiped once (`F4` debug panel -> New Game).
* **Generated Data:** `.tres` files under `res://data/defs/` are produced by the `res://tools/gen_*.py` generators (including `gen_class_trees.py`) and are **never hand-edited** — change the generator tables and re-run them. See [`implementation_plan.md`](implementation_plan.md) for build order.
* **Visual Isolation:** All gameplay entities keep placeholder `Polygon2D` / `ColorRect` visuals strictly inside a child `Visuals` node.
