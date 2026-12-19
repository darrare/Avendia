# Zone 1 Content & Progression Specification (`CONTENT_ZONE1.md`)

## 1. Zone Overview & World Map Layout (`zone_greenhollow_meadows`)
* **Theme & Atmosphere**: Bright, lighthearted *Henesys*-inspired sunlit meadows, rolling green hills, timber windmills, flower glades, and ancient grove ruins centered around **Greenhollow Village**, a cozy starter hub famed for its herbalists and alchemists.
* **Vertical Slice Level Range**: **Lv. 1–20** (Maps 1–3 form the curated 30-minute Lv. 1–10 linear onboarding arc; Maps 4–5 and the Core Gatekeeper Boss carry players to Lv. 20 and the mountain pass into **Zone 2: Ironpeak Crags**).
* **Map Progression Topology (1 Town + 5 Maps + 1 Core Boss)**:
  * **Hub Town**: `map_z1_town` (**Greenhollow Village**) — Sunlit town square with wooden jumping platforms, Unified Anvil, Material Storage Bank, Quest Board, and **Greenhollow Brewing Cauldrons**.
  * **Linear Combat Maps**:
    1. `map_z1_m1` (**Sunlit Pasture** — Lv. 1–3): Breezy multi-tier grassy hills and wooden fences; introduces movement, basic attacks, and Skill 1.
    2. `map_z1_m2` (**Whispering Orchard** — Lv. 4–6): Stacked apple/pine tree canopies + ladders; unlocks first **Sunpetal Herb Patch** safe-platform gather node, Auto-Potion Belt, and Auto Mode.
    3. `map_z1_m3` (**Dewcap Glade** — Lv. 7–10): Mossy stone terraces and giant toadstools; unlocks **Orchard Pine Tree** logging node and Greenhollow Cauldrons.
    4. `map_z1_m4` (**Bramblewood Hollow** — Lv. 11–14): Dense forest canopy bridges and elite stumpkin patrols.
    5. `map_z1_m5` (**Amber Hive Overlook** — Lv. 15–18): Sun-dappled cliffside hives guarding the mountain pass to Ironpeak; leads directly to the **Core Gatekeeper Boss (Sylvanus)**.

---

## 2. Town Facility: Greenhollow Brewing Cauldrons (`facility_z1_cauldrons`)
* **Core Loop**: Brews gathered herbs (`mat_sunpetal`, `mat_dewcap_shroom`) and monster drops (`mat_slime_gel`, `mat_pollen_dust`, `mat_amber_honey`) into **Crafting/Masterwork Reagents**, **Upward Material Transmutations**, and **Auto-Potion Belt** stacks.
* **Cauldron Queue Slots**: **3 Upgradeable Cauldron Bays** (Bay 1 unlocked via Orange Quest at Lv. 7; Bay 2 & Bay 3 unlocked with Gold + Monster Drops).

### Cauldron Upgrade Tiers

| Upgrade Tier | Unlock Cost | Brew Speed Multiplier | Double-Brew Proc Chance | Capacity per Queue |
| :--- | :--- | :--- | :--- | :--- |
| **Tier 1 (Copper Kettle)** | Quest Unlock (Lv. 7) | `1.0x` (`10s` per brew) | `0%` | `100` items |
| **Tier 2 (Bubbling Alembic)** | `500 Gold` + `25 Slime Gel` | `1.5x` (`6.7s` per brew) | `10%` | `500` items |
| **Tier 3 (Alchemist's Vat)** | `2,000 Gold` + `60 Pollen Dust` | `2.2x` (`4.5s` per brew) | `20%` | `2,500` items |
| **Tier 4 (Astral Distillery)** | `6,000 Gold` + `5 Verdant Essences` | `3.0x` (`3.3s` per brew) | `35%` | `10,000` items |

### Zone 1 Brewing & Transmutation Recipes
* **Crafting & Masterwork Reagents**:
  * `mat_herbal_resin` (**Herbal Resin**): `4x Sunpetal` + `2x Slime Gel` -> Used in T1 Anvil crafting & `+1..+4` Masterworking.
  * `mat_treated_plank` (**Treated Orchard Plank**): `4x Orchard Log` + `2x Dewcap Mushroom` -> Used in T1 Anvil weapons/armor & `+1..+4` Masterworking.
  * `cat_verdant_essence` (**Verdant Essence — Z1 Catalyst**): `25x Dewcap Mushroom` + `15x Amber Honey` -> Used for `+5` Masterwork milestone spikes and milestone rerolls.
* **Upward Material Transmutation (Forever-Useful Early Materials)**:
  * `transmute_dewcap`: `15x Sunpetal` -> `1x Dewcap Mushroom`
  * `transmute_verdant`: `50x Dewcap Mushroom` -> `1x Verdant Essence`
* **Auto-Potion Belt Brews** *(Equipped into Character Potion Belt slots; auto-consumed on expiration online or offline)*:
  * `pot_atk_t1` (**Sunpetal Draught — Rank I**): `30x Sunpetal` + `5x Slime Gel` -> `+6 Flat ATK` for `5 min`.
  * `pot_atk_t2` (**Concentrated Sunpetal Elixir — Rank II**): `150x Sunpetal` + `20x Pollen Dust` -> `+18 Flat ATK` for `5 min`.
  * `pot_exp_t1` (**Dewcap Study Tonic — Rank I**): `35x Dewcap Mushroom` + `8x Slime Gel` -> `+10% EXP Gain` for `10 min`.
  * `pot_luck_t1` (**Four-Leaf Tincture — Rank I**): `40x Dewcap Mushroom` + `10x Amber Honey` -> `+15 Luck` for `10 min`.
  * `pot_gather_t1` (**Forager's Cordial — Rank I**): `30x Sunpetal` + `15x Orchard Log` -> `+15% Gathering Speed & Yield` for `10 min`.

---

## 3. Safe-Platform Gathering Nodes (`node_z1_*`)
*Located on elevated, monster-free sanctuary platforms inside Maps 2–5 so characters in **Gather Mode** farm uninterrupted.*

| Node ID | Name | Location | Gather Skill | Base Tick Time | Yield & Drops |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `node_z1_sunpetal` | **Sunpetal Patch** | Map 2, Map 4 | Herbalism (`STR` Yield / `DEX` Speed / `INT` Rare / `WIS` Double) | `2.0s` (`~30/min` base) | `1–2 Sunpetal` (`8%` chance for `1 Dewcap Mushroom`) |
| `node_z1_orchard` | **Orchard Pine Tree** | Map 3, Map 4 | Logging (`STR` Yield / `DEX` Speed / `INT` Rare / `WIS` Double) | `2.5s` | `1–2 Orchard Log` (`5%` chance for `1 Amber Sap` *(reserved for future recipes)*) |
| `node_z1_dewcap` | **Glowing Toadstool** | Map 3, Map 5 | Herbalism (`STR` Yield / `DEX` Speed / `INT` Rare / `WIS` Double) | `2.5s` | `1–2 Dewcap Mushroom` (`4%` chance for `1 Verdant Essence`) |
| `node_z1_dormant_mine` | **Mossy Copper Vein** *(Dormant)* | Map 3, Map 5 | Mining *(Unlocked in Zone 2 Ironpeak Crags)* | `3.5s` | Retroactively activates once Zone 2 Ironpeak Smelting Furnaces are built. |
| `node_z1_dormant_hunt` | **Meadow Stag Trail** *(Dormant)* | Map 4 | Hunting *(Unlocked in Zone 3 Skywatch Highlands)* | `4.0s` | Retroactively activates once Zone 3 Skywatch Tanning Racks are built. |

---

## 4. Zone 1 Monsters & Overkill / Multi-Kill Scaling (`enemy_z1_*`)
* **Overkill / Multi-Kill Formula**: When a single hit deals damage `>= 2.0x` a regular monster's Max HP, it triggers a **Multi-Kill** (`floor(Damage / MaxHP)` kills credited simultaneously, capped at `5x` in Zone 1), multiplying EXP, Gold, and monster material drops.

| Enemy ID | Name | Map | Lv. | Max HP | ATK | Signature Drop (`Chance`) | Gear / Catalyst Drop |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `enemy_z1_slime` | **Green Meadow Slime** | Map 1 | `1–3` | `45` | `6` | `mat_slime_gel` (`65%`) | White/Green T1 Armor (`8%`) |
| `enemy_z1_shroom` | **Bouncy Shroomling** | Map 2 | `4–6` | `95` | `11` | `mat_dewcap_shroom` (`55%`) | Green/Blue T1 Weapons (`8%`) |
| `enemy_z1_stump` | **Mossy Stumpkin** | Map 3 | `7–10` | `180` | `18` | `mat_orchard_log` (`60%`) | Green/Blue T1 Gear (`10%`) |
| `enemy_z1_sprite` | **Pollen Flutter-Sprite** | Map 4 | `11–14` | `320` | `28` | `mat_pollen_dust` (`55%`) | Blue/Purple T1 Gear (`10%`) |
| `enemy_z1_hornet` | **Amber Guard Hornet** | Map 5 | `15–18` | `520` | `40` | `mat_amber_honey` (`55%`) | Purple T1 Gear (`10%`), `cat_verdant_essence` (`3%`) |

---

## 5. Diegetic Onboarding & Color-Coded Quests (`quest_z1_*`)

### Orange Mainline Quests (Linear Lv. 1–10 Onboarding + Zone Clear)
1. `quest_z1_o1` (**Welcome to Greenhollow** — *Lv. 1*): Defeat `5` Green Meadow Slimes in Sunlit Pasture (Map 1).
   * *Unlocks*: **Skill 1** slot & **Shared Account Bag** ("Deposit All Materials" button).
2. `quest_z1_o2` (**Roots & Branches** — *Lv. 3*): Reach Lv. 3 and spend your first **Skill Point** in the 12-Node Cluster Skill Tree.
   * *Unlocks*: **Skill 2** slot & **World Map Quick-Teleport**.
3. `quest_z1_o3` (**Harmony with Nature** — *Lv. 4*): Harvest `10` Sunpetals from the safe platform in Whispering Orchard (Map 2), then toggle **Auto Mode** for `15` seconds.
   * *Unlocks*: **Auto-Combat / Auto-Gather Toggle**, **Auto-Potion Belt (2 Slots)**, & **Skill 3** slot.
4. `quest_z1_o4` (**Bubbling Beginnings** — *Lv. 7*): Gather `8` Orchard Logs in Dewcap Glade (Map 3) and brew `4` Herbal Resins in Greenhollow's Cauldron.
   * *Unlocks*: **Greenhollow Cauldron Bay 1**, **Unified Crafting Anvil**, & **Skill 4** slot.
5. `quest_z1_o5` (**Artisan's Touch** — *Lv. 9*): Craft `1` T1 Weapon at the Anvil and Masterwork it to **`+2`**.
   * *Unlocks*: **2nd Character Roster Slot** (`RosterData.DEFAULT_SLOTS_UNLOCKED = 1`; every extra slot is unlocked via progression/quests) & Quick-Swap Roster Bar.
6. `quest_z1_o6` (**Guardian of the Pass** — *Lv. 18*): Defeat **Sylvanus, Corrupted Grove Guardian** (Zone 1 Core Gatekeeper Boss).
   * *Unlocks*: **Zone 1 Crafting Augment** (raises Anvil ceiling from 75th to 100th percentile) & the **Zone 2: Ironpeak Crags Mountain Pass**.

### Yellow One-Time Side Quests (Permanent Account & Build Rewards)
* `quest_z1_y1` (**Toadstool Terrace Ambush** — *Map 3*): Clear the upper canopy ambush (`15` Mossy Stumpkins). -> **Reward**: `+1 Skill Point` (Account-wide) + `150 Gold`.
* `quest_z1_y2` (**Alchemist's Apprentice** — *Greenhollow Village, Lv. 12*): Brew `10` Sunpetal Draughts (`pot_atk_t1`) and equip them in your Auto-Potion Belt. -> **Reward**: **3rd Auto-Potion Belt Slot** + `+1 Skill Point`.

### Blue Unlimited Repeatables (Fast Turn-In Loop)
* `quest_z1_b1` (**Pasture Pest Control**): `20` Green Meadow Slimes -> `120 EXP` + `45 Gold` + `10 Sunpetal`.
* `quest_z1_b2` (**Apothecary Supply**): Turn in `20` Dewcap Mushrooms -> `180 EXP` + `65 Gold`.
* `quest_z1_b3` (**Pollen Harvest**): `25` Pollen Flutter-Sprites -> `450 EXP` + `140 Gold` + `20%` chance for `1 Verdant Essence`.

---

## 6. Zone 1 Core Gatekeeper Boss (`boss_z1_core`)
*Optional Side Bosses and Challenge Dungeons are archived in `../Future/FUTURE_EXPANSION.md` for post-vertical-slice updates.*

### Sylvanus, Corrupted Grove Guardian (`boss_z1_core` — Lv. 19, End of Map 5)
* **Stats**: `11,500 HP` | `78 ATK` | `20% Armor` | `20% Magic Res`
* **Telegraphed 2D Platformer Mechanics**:
  * *Overgrowth Surge*: Floods the bottom floor with thorny vines for `5.0s`, forcing the player onto upper one-way platforms.
  * *Sunbeam Sweep*: Sweeps a horizontal solar beam across the middle tier (`drop-through` or `double-jump` over).
  * *Heartwood Exposed (`<30% HP`)*: Takes `+25%` increased damage while shedding glowing Verdant Orbs.
* **Curated Loot Table & Unlocks**:
  * **First Kill Unlocks**: `aug_zone1_greenhollow` (**Zone 1 Crafting Augment**: raises Anvil ceiling from 75th to 100th percentile) & **Zone 2 (Ironpeak Crags) Mountain Pass**.
  * **Target Drops**: All T1 Weapons, Off-Hands, and Armor (Epic `45%`, Legendary `18%`), `2–3x cat_verdant_essence`, and `500–800 Gold`.

---

## 7. Godot `.tres` Schemas (`MapDef` & `QuestDef` for Phase 5)
```gdscript
# res://data/defs/MapDef.gd
class_name MapDef
extends Resource

@export var id: StringName # e.g., &"map_z1_m1"
@export var zone_id: StringName = &"zone_greenhollow_meadows"
@export var display_name: String
@export var scene_path: String
@export var recommended_level: int = 1
@export var is_town: bool = false
@export var connected_map_ids: Array[StringName] = []
@export var enemy_spawns: Array[Dictionary] = [] # [{ "enemy_id": &"enemy_z1_slime", "max_count": 6 }]
@export var gather_node_ids: Array[StringName] = []
```

```gdscript
# res://data/defs/QuestDef.gd
class_name QuestDef
extends Resource

@export var id: StringName # e.g., &"quest_z1_o1"
@export var title: String
@export var quest_type: StringName # &"ORANGE_MAIN", &"YELLOW_SIDE", &"BLUE_REPEAT"
@export var required_level: int = 1
@export var prerequisite_quest_id: StringName = &""
@export var objective_type: StringName # &"KILL", &"GATHER", &"BREW", &"CRAFT", &"MASTERWORK", &"BOSS"
@export var target_id: StringName
@export var target_count: int = 1
@export var reward_exp: int = 100
@export var reward_gold: int = 50
@export var reward_items: Dictionary = {} # { "mat_sunpetal": 10 }
@export var unlock_flag: StringName = &"" # e.g., &"UNLOCK_CAULDRON_1", &"UNLOCK_ZONE_2"
```
