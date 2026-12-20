> **Summary:** Defines Zone 0 (Trial Grounds, `zone_tutorial`), the one-time account-wide 5-map onboarding zone that teaches movement, combat, Potion Belt healing, gathering, vertical traversal, Auto Mode, Job Web Skill Tree, and gear drops before warping to Greenhollow Village; read this when building or tuning the new-player tutorial flow.
> **Code Touchpoints:** `res://maps/zone0/`, `res://maps/game_world.tscn`, `res://entities/enemies/training_dummy/`, `res://entities/bosses/`, `res://systems/progression/unlock_flags.gd`, `res://systems/progression/tutorial_rules.gd`, `res://systems/core/map_catalog.gd`, `res://ui/world_map/`

# Zone 0: Trial Grounds (`zone_tutorial`)

*One-time, account-wide onboarding zone (`SAVE_VERSION = 4`). Keep all scenes 100% graybox-first (`Visuals` placeholders). For shared stat formulas, item IDs, gear rolling, Potion Belt mechanics, and Auto-AI rules, follow the linked canonical docs instead of duplicating them here.*

* **Core Stats & Combat Math:** [`../master_spec.md`](../master_spec.md)
* **Canonical IDs & `UnlockFlags`:** [`../data_ids.md`](../data_ids.md)
* **Class Rules & Job Web Skills:** [`../Classes/class_rules.md`](../Classes/class_rules.md)
* **Potion Belt & Flat Healing Draughts:** [`../GameplayFeatures/bank_and_potions.md`](../GameplayFeatures/bank_and_potions.md)
* **Equipment, Drop Rarity & Class-Filtered Drops:** [`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)
* **Auto-AI & Roster Rules:** [`../GameplayFeatures/roster_and_idle.md`](../GameplayFeatures/roster_and_idle.md)
* **Destination Hub (`map_z1_town`):** [`zone_1.md`](zone_1.md)

---

## 1. One-Time Access & 5-Map Progression Flow
* **Account-Wide One-Time Gate:** A brand-new account spawns on `map_z0_m1`. Once `UNLOCK_ZONE_0_COMPLETE` is granted on `map_z0_m5`, **Zone 0 is permanently locked account-wide** (removed/locked on the World Map) and **every future character** created on the roster spawns directly in **Greenhollow Village (`map_z1_town`)**.
* **Linear Progression (`Lv. 1–4`):**

```
M1 Training Courtyard → M2 Slime Paddock → M3 Quiet Clearing → M4 Ascent Ridge → M5 Guardian's Hollow (Mini-Boss) ──[One-Time Warp]──▶ Greenhollow Village (map_z1_town)
```

| Map ID | Display Name | Role / Level | Gate & Teaching Focus |
| :--- | :--- | :--- | :--- |
| `map_z0_m1` | **Training Courtyard** | Safe (`Lv. 1`, No Mobs) | Starting map. NPC guides movement (walk, jump, double-jump, drop-through) and attacking a `TrainingDummy` with the class's Lv. 1 **Basic Skill** (all classes start with `1` Basic Skill + `4` empty hotbar slots unlocked later via the Job Web; see [`../Classes/class_rules.md`](../Classes/class_rules.md)). |
| `map_z0_m2` | **Slime Paddock** | Combat (`Lv. 1`) | Requires **`10` kills**. Drop table is **only Gold + Minor Healing Draught (`pot_heal_t1`)**. NPC teaches **Potion Belt** (`UNLOCK_POTION_BELT`) and flat-HP self-healing. |
| `map_z0_m3` | **Quiet Clearing** | Gathering (No Mobs) | Hosts starter Herbalism, Logging, and Mining nodes (each active immediately with base + rare drops); teaches harvesting (`GatherNode`) and `"Deposit All Materials"` into static `MaterialStorage` (the M3 quest grants `UNLOCK_BAG` so the Bag is available; M4 re-affirms it for gear). |
| `map_z0_m4` | **Ascent Ridge** | Vertical Combat (`Lv. 2–3`) | **Entrance portal is far below the exit portal.** Teaches vertical platforming, **Auto Mode** (`UNLOCK_AUTO_MODE`), **Job Web Skill Tree** (`UNLOCK_SKILL_TREE`), and **dropped equipment** (`UNLOCK_BAG`). |
| `map_z0_m5` | **Guardian's Hollow** | Mini-Boss (`Lv. 4`) | Single large, super-easy **Elite Mini-Boss**. Defeating it triggers a **loot explosion**, sets `UNLOCK_ZONE_0_COMPLETE`, and warps the player to **`map_z1_town`**. |

* **Quest-Gated Portals:** Each Zone 0 portal stays sealed until the previous map's Orange quest is turned in (`MapDef.requires_quest_id`): M2 needs `quest_z0_o1`, M3 needs `quest_z0_o2`, M4 needs `quest_z0_o3`, M5 needs `quest_z0_o4`. Kill counts alone never open a tutorial portal.
* **Follow-Up Quest:** Turning in *Basic Training* makes the Instructor offer `quest_z0_o1b` ("To the Slime Paddock", `VISIT_MAP map_z0_m2`, handed in to the Healer), which in turn unlocks the Healer's `quest_z0_o2`.
* **Chained Travel Quests:** Every Zone 0 Orange quest is followed by a "go to the next map" quest, handed in to the next guide: `quest_z0_o1b` (Instructor -> Healer, M2), `quest_z0_o2b` (Healer -> Gatherer, M3), `quest_z0_o3b` (Gatherer -> Pathfinder, M4), `quest_z0_o4b` (Apprentice -> Herald, M5). Each next main quest requires the previous travel quest.
* **Ascent Ridge NPCs:** the Pathfinder (`npc_z0_pathfinder`) at the foot of the ridge gives `quest_z0_o4`; it is handed in to his Apprentice (`npc_z0_apprentice`) beside the exit portal at the top, who then gives `quest_z0_o4b`.
* **Login Screen:** The game always boots to an opaque login screen (`RosterPanel` login mode): select a saved hero or create one before the world loads.

---

## 2. Map 3 Gathering Nodes (`node_z0_*`)
Placed on `map_z0_m3` with zero monsters so the player can practice each active gathering skill safely before combat resumes on `map_z0_m4`. Nodes reuse Zone 1 materials so no orphan tutorial-only items remain in `MaterialStorage`:

| Node ID | Name | Map | Skill | Base Tick | Base & Rare Drops (IDs in [`../data_ids.md`](../data_ids.md)) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `node_z0_herb` | **Meadow Sunpetal** | M3 | Herbalism | `1.5s` | `mat_sunpetal` *(rare: `mat_sunpetal_nectar`)* |
| `node_z0_tree` | **Sapling Pine** | M3 | Logging | `2.0s` | `mat_orchard_log` *(rare: `mat_amber_sap`)* |
| `node_z0_ore` | **Surface Copper Seam** | M3 | Mining | `2.5s` | `mat_copper_ore` *(rare: `mat_gem_fragment` + Tier 1 Chipped Gems `gem_*_t1`)* |

*(Exact yield quantities and rare-drop percentages live canonically in `res://data/defs/`.)*

---

## 3. Tutorial Mobs & Restricted Drop Tables (`enemy_z0_*`)
* **Loot Behavior:** All physical drops fly to the player before collection; equipment drops on `map_z0_m4` and `map_z0_m5` are class-filtered base item templates whose rarity and stat rolls scale with the character's `DROP_RARITY` and `LUCK` ([`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)).

| Enemy ID | Name | Map | Lv. | Max HP | ATK | Drop Table (Base Items Only) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `training_dummy` | **Practice Dummy** | M1 | `1` | Invulnerable / Respawning | `0` | None (`0` drops). |
| `enemy_z0_slime` | **Paddock Slime** | M2 | `1` | `25` | `3` | **Gold + `pot_heal_t1` ONLY** — no gear or materials. |
| `enemy_z0_crawler` | **Ridge Crawler** | M4 | `2–3` | `55` | `6` | Gold, dual-source starter T1 gear templates, `pot_heal_t1`. |

*(Exact drop rates and gold ranges live canonically in `res://data/defs/`.)*

---

## 4. NPC Onboarding & Feature Unlocks
Each map features a guide NPC (`QuestGiverRules` `!`/`?` indicators, `QuestDialog`, click-to-walk via `Interactable` + `InteractWalker`) that unlocks HUD features progressively:
* **M1 Instructor:** Teaches left/right movement, jump/double-jump, one-way `Down + Jump` drop-through, and fighting the `TrainingDummy` with the Lv. 1 **Basic Skill**.
* **M2 Healer:** Assigns the **`10`-kill** objective; explains that slimes drop **Gold and Minor Healing Draughts (`pot_heal_t1`)**, how to slot `pot_heal_t1` into the dedicated **`HEAL` belt slot**, and how flat-HP auto-heal / manual heal (`H`) work ([`../GameplayFeatures/bank_and_potions.md`](../GameplayFeatures/bank_and_potions.md)).
* **M3 Gatherer:** Walks the player through harvesting Herbalism, Logging, and Mining nodes (highlighting base + rare drops) and clicking `"Deposit All Materials"` into static, always-sorted `MaterialStorage`.
* **M4 Pathfinder:** Positioned near the bottom entrance portal; introduces the **Job Web Skill Tree** (`K` — pointing out how active skill nodes fill the `4` empty hotbar slots), **dropped equipment** (`I` Bag, Effective DMG/DEF compare, & equipping), and **Auto Mode** (`T` — reminding the player Auto Mode only attacks on the target's platform while climbing toward the high exit portal; see [`../GameplayFeatures/roster_and_idle.md`](../GameplayFeatures/roster_and_idle.md)).
* **M5 Herald:** Positioned before the Elite arena; prepares the player for the final test and triggers the post-kill celebration/warp to `map_z1_town`.

---

## 5. Map 5 Elite Mini-Boss & Zone 1 Transition (`boss_z0_elite`)
* **Location:** `map_z0_m5` (**Guardian's Hollow**).
* **Visuals:** **100% graybox** oversized `Polygon2D` / `ColorRect` inside its child `Visuals` node.
* **Tuning (Super-Easy Onboarding Boss):** `Lv. 4` | `260 HP` | `75 ATK` (the slam takes about a quarter of a 300 HP hero; a hit is a warning, never a one-shot) | `0%` Armor/Res. Uses `1` slow, clearly telegraphed ground slam (`1.5s` wind-up) so players can practice jumping or dodging without punishing failure.
* **Loot Explosion & Completion Flow:**
  1. Defeating `boss_z0_elite` spawns a celebratory physical **Loot Explosion** (burst of Gold coins, `pot_heal_t1` stacks, and `1` class-filtered T1 starter item rolled with the tutorial **`+25` `boss_rarity_bonus`** and guaranteed **Uncommon+** floor; [`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)).
  2. After loot collection (or interacting with the exit/Herald prompt), the game grants **`UNLOCK_ZONE_0_COMPLETE`** (account-wide) and **`UNLOCK_WORLD_MAP`** ([`../data_ids.md`](../data_ids.md)).
  3. The player is **automatically warped to `map_z1_town` (Greenhollow Village)** to begin Zone 1 ([`zone_1.md`](zone_1.md)).

---

## 6. Canonical `.tres` & Flag Touchpoints
* `res://data/defs/MapDef.gd` (`map_z0_m1`–`map_z0_m5` definitions)
* `res://data/defs/EnemyDef.gd` (`enemy_z0_slime`, `enemy_z0_crawler`, `boss_z0_elite`)
* `res://data/defs/QuestDef.gd` & `res://data/defs/QuestObjectiveDef.gd`
* `res://systems/progression/unlock_flags.gd` (`UNLOCK_ZONE_0_COMPLETE` — account-wide one-time lock)
* `res://systems/core/map_catalog.gd` (routes new accounts to `map_z0_m1` until `UNLOCK_ZONE_0_COMPLETE`, then routes new characters to `map_z1_town`)
