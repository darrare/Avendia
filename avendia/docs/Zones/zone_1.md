> **Summary:** Defines Zone 1 (Greenhollow Meadows) town-first 15-map non-merging branching tree, named Greenhollow NPC cast, Bestiary Monolith, 24h jump quests, single-map active gathering nodes, monsters, mini-bosses, and Sylvanus; read this when working on Zone 1 maps, NPCs, quests, enemies, or boss arenas.
> **Code Touchpoints:** `res://maps/zone1/`, `res://maps/game_world.tscn`, `res://tools/gen_zone1_maps.py`, `res://tools/gen_zone1_content.py`, `res://entities/bosses/`, `res://systems/progression/`, `res://ui/world_map/`, `res://ui/quest_log/`

# Zone 1: Greenhollow Meadows (`zone_greenhollow_meadows`)

*Canonical doc (`SAVE_VERSION = 4`). Keep all scenes 100% graybox-first (`Visuals` placeholders). For town facilities, item stats, and economy formulas, follow the linked canonical docs instead of duplicating numbers here.*

* **Canonical IDs & `UnlockFlags`:** [`../data_ids.md`](../data_ids.md)
* **Brewing Cauldrons & Potions:** [`../GameplayFeatures/cauldron.md`](../GameplayFeatures/cauldron.md)
* **Crafting Bench (Forge):** [`../GameplayFeatures/crafting_bench.md`](../GameplayFeatures/crafting_bench.md)
* **Monster Catalysts:** [`../GameplayFeatures/catalysts.md`](../GameplayFeatures/catalysts.md)
* **Anvil (Masterworking, Gems & Salvage):** [`../GameplayFeatures/anvil.md`](../GameplayFeatures/anvil.md)
* **Bank, Material Storage & Flat Healing Draughts:** [`../GameplayFeatures/bank_and_potions.md`](../GameplayFeatures/bank_and_potions.md)
* **Items, Drop Rarity & Chase Gear:** [`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)
* **Affixes & Legendaries:** [`../GameplayFeatures/affixes.md`](../GameplayFeatures/affixes.md)
* **Quests, Tutorials & NPC Discovery:** [`../GameplayFeatures/quests.md`](../GameplayFeatures/quests.md)
* **Bestiary Monolith & Boss Tiers (`1–10`):** [`../GameplayFeatures/bestiary_monolith.md`](../GameplayFeatures/bestiary_monolith.md)
* **World Secrets, 24h Jump Quests & Bonus Nodes:** [`../GameplayFeatures/world_secrets.md`](../GameplayFeatures/world_secrets.md)
* **Cross-System Rules & Boss Augments:** [`../GameplayFeatures/cross_system_features.md`](../GameplayFeatures/cross_system_features.md)
* **Roster, Auto-AI & Offline Gains:** [`../GameplayFeatures/roster_and_idle.md`](../GameplayFeatures/roster_and_idle.md)
* **One-Time Tutorial Prelude:** [`zone_0.md`](zone_0.md) *(players arrive in Greenhollow Village after Zone 0; subsequent characters spawn here directly)*

---

## 1. Town-First 15-Map Non-Merging Tree & Progression Gating
Maps use **vertical layouts** connected by a **node-graph World Map** (`res://ui/world_map/`) with Quick-Teleport. **Level Range:** `Lv. 1–20` across **Greenhollow Village** + **`15` field maps (`M1`–`M15`)**.

**Strict Tree Rule (No Reconnecting Branches):** Once the map splits at `M4` into the **North Canopy** and **South Hollow**, those two branches **never cross-link or merge back together**. The same rule holds where `M13` splits into `M14` and `M15`.

```mermaid
flowchart LR
    Town["Greenhollow Village (Town)"] --> M1["M1 Sunlit Pasture"]
    M1 --> M2["M2 Whispering Orchard"]
    M2 --> M3["M3 Cloverfield Slope"]
    M3 --> M4["M4 Dewcap Crossroads"]
    M4 --> M5["M5 Dewcap Glade (North Canopy)"]
    M5 --> M7["M7 Mossroot Canopy"]
    M7 --> M9["M9 Bramblewood Hollow"]
    M9 --> M11["M11 Sunbeam Treetops (Mini-Boss: Suncrest Moth)"]
    M11 --> M13["M13 Amber Hive Overlook"]
    M13 --> M14["M14 Thornwall Bastion (Account SP Chain)"]
    M13 --> M15["M15 Heartwood Sanctum"]
    M15 --> Boss["Sylvanus (Boss)"]
    M4 --> M6["M6 Coppervein Gulch (South Hollow)"]
    M6 --> M8["M8 Fernshadow Ravine"]
    M8 --> M10["M10 Hollowtrunk Warren"]
    M10 --> M12["M12 Amber Sap Cavern (Mini-Boss: Ironbark Goliath)"]
```

| Map ID | Display Name | Branch / Role (`Lv.`) | Connections, Gate & Notable Feature |
| :--- | :--- | :--- | :--- |
| `map_z1_town` | **Greenhollow Village** | **Hub Town (Start)** | Starting hub after `UNLOCK_ZONE_0_COMPLETE`. Houses **Crafting Bench**, **Anvil**, **Brewing Cauldrons**, **Account Bank**, **Material Storage**, **Bestiary Monolith**, and named NPCs (Section 5). |
| `map_z1_m1` | **Sunlit Pasture** | Trunk (`Lv. 1–2`) | Entry meadow outside town. *(Lv. 1–3 slimes intentionally serve new alts too.)* |
| `map_z1_m2` | **Whispering Orchard** | Trunk (`Lv. 2–4`) | Hosts **Sunpetal Patch** (`node_z1_sunpetal`). |
| `map_z1_m3` | **Cloverfield Slope** | Trunk (`Lv. 4–5`) | Hosts **Orchard Pine Tree** (`node_z1_orchard`) & **24h Jump Quest** chest (Section 6). |
| `map_z1_m4` | **Dewcap Crossroads** | Trunk (`Lv. 5–6`) | **Permanent fork** into **North Canopy (`M5`)** and **South Hollow (`M6`)**. Field NPC **Warden Tamsin** explains both branches. |
| `map_z1_m5` | **Dewcap Glade** | *North* (`Lv. 6–8`) | Gate: **`25` per-character kills on `M4`** (matches `M6`). Hosts **Glowing Toadstool** (`node_z1_dewcap`). |
| `map_z1_m7` | **Mossroot Canopy** | *North* (`Lv. 8–10`) | Wind-gust updraft platforms; ranged Wisp/Sprite packs. |
| `map_z1_m9` | **Bramblewood Hollow** | *North* (`Lv. 10–12`) | Dense vertical canopy & bounce mushrooms; **24h Jump Quest** chest (Section 6). |
| `map_z1_m11` | **Sunbeam Treetops** | *North* (`Lv. 12–14`) | High-altitude arena hosting **North Mini-Boss: Suncrest Moth** (`boss_z1_mini_canopy`). |
| `map_z1_m13` | **Amber Hive Overlook** | *North* (`Lv. 14–16`) | Field NPC **Herald Corin**. **Permanent fork** to `M14` and `M15`. |
| `map_z1_m14` | **Thornwall Bastion** | *North Leaf* (`Lv. 16–17`) | Same EXP, loot, and density tier as neighboring maps. Hosts Zone 1's **non-mainline Orange account skill-point chain** ending in a **`3`-wave Corrupted Shrine ambush** (`+1 legacy_skill_points`). |
| `map_z1_m15` | **Heartwood Sanctum** | *North Leaf* (`Lv. 17–18`) | Final approach leading directly to **Sylvanus** (`boss_z1_core`, **Tiers `1–10`**). |
| `map_z1_m6` | **Coppervein Gulch** | *South* (`Lv. 6–8`) | Gate: **`25` per-character kills on `M4`** (matches `M5`). Hosts **Mossy Copper Vein** (`node_z1_copper`). |
| `map_z1_m8` | **Fernshadow Ravine** | *South* (`Lv. 8–10`) | Root-cavern platforming; armored Copperback Beetle packs; rare single-tap **Rich Copper Vein** bonus spawn ([`world_secrets.md`](../GameplayFeatures/world_secrets.md)). |
| `map_z1_m10` | **Hollowtrunk Warren** | *South* (`Lv. 10–12`) | Tight vertical tunnels; Mossy Stumpkin & Amberbark Treant packs; **Yellow** quest helm (`quest_z1_y3`); rare single-tap **Rich Copper Vein** bonus spawn. |
| `map_z1_m12` | **Amber Sap Cavern** | *South Leaf* (`Lv. 12–14`) | Standalone capstone cavern hosting **South Mini-Boss: Ironbark Goliath** (`boss_z1_mini_hollow`) & **24h Jump Quest** chest (Section 6). |

### Branch Mechanical Identities
* **North Canopy (`M5 -> M7 -> M9 -> M11 -> M13 -> {M14, M15}`):** High verticality, **bounce mushrooms & wind-gust updrafts**, mobile ranged/flying skirmishes (*Wisps*, *Sprites*, *Hornets*), culminating in **Suncrest Moth** (`M11`) and **Sylvanus** (`M15`).
* **South Hollow (`M6 -> M8 -> M10 -> M12`):** Cavern/root platforming with sturdier melee packs (*Beetles*, *Stumpkins*, *Treants*), **active Copper mining (`M6`)**, culminating in **Ironbark Goliath** (`M12`).

---

## 2. Single-Map Active Gathering Nodes (`node_z1_*`)
No dormant nodes exist in Zone 1. Each gathering node lives on **one dedicated map** on monster-free sanctuary platforms and yields **one base material** plus **one meaningful rare drop** (`STR` Yield, `DEX` Speed, `INT` Rare, `WIS` Double Proc — see [`../master_spec.md`](../master_spec.md)).

| Node ID | Name | Dedicated Map | Skill | Base Drop | Rare Drop (Gameplay Impact) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `node_z1_sunpetal` | **Sunpetal Patch** | `M2` (**Whispering Orchard**) | Herbalism | `mat_sunpetal` | `mat_sunpetal_nectar` (**Radiant Nectar** — Rank II potions & Bench Min Rarity upgrade) |
| `node_z1_orchard` | **Orchard Pine Tree** | `M3` (**Cloverfield Slope**) | Logging | `mat_orchard_log` | `mat_amber_sap` (**Golden Amber Sap** — Bench Roll Ceiling & Double-Craft upgrades) |
| `node_z1_dewcap` | **Glowing Toadstool** | `M5` (**Dewcap Glade**) | Herbalism | `mat_dewcap_shroom` | `mat_dewcap_spore` (**Dewcap Spore** — Rank II Utility potions) |
| `node_z1_copper` | **Mossy Copper Vein** | `M6` (**Coppervein Gulch**) | Mining | `mat_copper_ore` *(Z1 craft/bench/repair; smelts into Copper Bar in Zone 2)* | **`mat_gem_fragment`** + direct **Tier 1 Chipped Gems (`gem_*_t1`)** ([`../GameplayFeatures/anvil.md`](../GameplayFeatures/anvil.md)) |

*(Exact tick durations, yields, and rare-drop percentages live canonically in `res://data/defs/`. Gathering materials never drop from monsters — monsters drop dedicated monster-drop IDs below.)*

---

## 3. Monsters, Overlapping Spawns & Base Loot Tables (`enemy_z1_*`)
* **Shared Graybox Behavior Components (No Per-Mob Code Duplication):** Build enemy movement and attacks from **reusable, composable behavior scripts** referenced by `EnemyDef` (e.g., `JumpMover`, `FlyChaseMover` — ignores ground & flies randomly until player enters aggro range, `ProjectileAttacker`, `FrontalGuard`, `DelayedSlam`, `DashBlink`, `LungeAmbush`, `HoverDive`).
* **Strict Separation of Gathering vs. Monster Drops:** Gathering materials (`mat_sunpetal`, `mat_dewcap_shroom`, `mat_orchard_log`, `mat_copper_ore`) come from their single dedicated map node above (plus rare single-tap bonus spawns in [`world_secrets.md`](../GameplayFeatures/world_secrets.md)). Monsters drop **monster-drop IDs** (`mat_slime_gel`, `mat_spore_cap`, `mat_heartwood_shard`, `mat_pollen_dust`, `mat_amber_honey`) that synthesize **Monster Catalysts** ([`../GameplayFeatures/catalysts.md`](../GameplayFeatures/catalysts.md)).
* **Kill Credit Split:** Map-gate kill counts (`M4 -> M5/M6`) are **per-character**; Bestiary Monolith kill counts are **account-wide** ([`../GameplayFeatures/bestiary_monolith.md`](../GameplayFeatures/bestiary_monolith.md)).
* **Character-Driven Loot Rules:** Loot tables list **base item IDs only** (never hardcoded rarities). Rarity and stat roll quality scale with the active character's `DROP_RARITY` and `LUCK` ([`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)); `INT` increases drop **frequency** (`DROP_RATE`), not rarity. **Craft-Only** and **Quest-Only** items never appear in mob tables.

| Enemy ID | Name | Maps | Lv. | Max HP | ATK | Shared Behavior / Tell | Monster Drop -> Catalyst Family | Base Gear Drops (IDs in [`items_and_loot.md`](../GameplayFeatures/items_and_loot.md)) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `enemy_z1_slime` | **Green Meadow Slime** | `M1`, `M2` | `1–3` | `45` | `6` | `JumpMover` (hop cycle) | `mat_slime_gel` -> `cat_mon_z1_gel` | `item_z1_boots`, `pot_heal_t1` |
| `enemy_z1_shroom` | **Bouncy Shroomling** | `M2`, `M3`, `M4` | `2–5` | `95` | `11` | `JumpMover` + radial bounce puff | `mat_spore_cap` -> `cat_mon_z1_spore` | `item_z1_pants`, `item_z1_ring` |
| `enemy_z1_wisp` | **Dewcap Wisp** | `M4`, `M5`, `M7` | `5–9` | `155` | `16` | `FlyChaseMover` + `ProjectileAttacker` | `mat_pollen_dust` -> `cat_mon_z1_pollen` | `item_z1_staff`, `item_z1_offhand_tome`, **`item_z1_chase_boots`** *(Drop-Only Chase)* |
| `enemy_z1_beetle` | **Copperback Beetle** | `M6`, `M8` | `6–10` | `170` | `17` | `FrontalGuard` (reduces frontal hits) | `mat_slime_gel` -> `cat_mon_z1_gel` | `item_z1_greatsword`, `item_z1_boots` |
| `enemy_z1_stump` | **Mossy Stumpkin** | `M8`, `M10` | `8–12` | `220` | `20` | `DelayedSlam` (slow root slam) | `mat_heartwood_shard` -> `cat_mon_z1_wood` | `item_z1_pants`, `item_z1_greatsword` |
| `enemy_z1_sprite` | **Pollen Flutter-Sprite** | `M7`, `M9`, `M11` | `9–13` | `320` | `28` | `FlyChaseMover` + `DashBlink` | `mat_pollen_dust` -> `cat_mon_z1_pollen` | `item_z1_ring`, `item_z1_staff` |
| `enemy_z1_sapling` | **Amberbark Treant** | `M10`, `M12` | `11–14` | `430` | `35` | `ProjectileAttacker` (arcing sap glob) | `mat_heartwood_shard` -> `cat_mon_z1_wood` | `item_z1_chest`, **`item_z1_chase_ring`** *(Drop-Only Chase)* |
| `enemy_z1_stalker` | **Thornscale Stalker** | `M11`, `M13`, `M14` | `13–17` | `490` | `39` | `LungeAmbush` (short telegraphed dash) | `mat_amber_honey` -> `cat_mon_z1_amber` | `item_z1_amulet`, `item_z1_greatsword`, `item_z1_staff` |
| `enemy_z1_hornet` | **Amber Guard Hornet** | `M13`, `M14`, `M15` | `15–18` | `550` | `42` | `FlyChaseMover` + `HoverDive` | `mat_amber_honey` -> `cat_mon_z1_amber` | `item_z1_chest`, `item_z1_ring`, **`item_z1_chase_blade`** / **`item_z1_chase_staff`** *(Drop-Only Chase)*, `ess_z1_verdant` |

*(Exact drop chances, gold ranges, and base stats live canonically in `res://data/defs/` via `res://tools/gen_zone1_content.py`.)*

---

## 4. Branch Mini-Bosses & Core Gatekeeper Boss (Sylvanus)
*All bosses use **100% graybox** `Polygon2D` / `ColorRect` inside their child `Visuals` node. Bosses add a fixed `boss_rarity_bonus` to the active character's `DROP_RARITY` ($R$) and guarantee Rare+ gear rolls while still scaling with character $R$ ([`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)). Respecs and loadout swaps lock during active boss fights ([`../Classes/class_rules.md`](../Classes/class_rules.md)).*

### North Mini-Boss: Suncrest Moth (`boss_z1_mini_canopy` — `M11`)
* Aerial hover-and-dive pattern with telegraphed dust bursts across upper canopy platforms.
* **Chase Drop:** **`item_z1_chase_amulet`** (**Suncrest Charm** — high `DROP_RARITY` / `MOVE_SPEED` drop-only amulet) + `ess_z1_verdant`.

### South Mini-Boss: Ironbark Goliath (`boss_z1_mini_hollow` — `M12`)
* Heavy armored bruiser with ground-pound shockwaves and a slow root-sweep telegraphed across the cavern floor.
* **Chase Drop:** **`item_z1_chase_shield`** (**Goliath's Barkward**, Warrior) / **`item_z1_chase_codex`** (**Rootbound Codex**, Mage) + `ess_z1_verdant`.

### Core Gatekeeper Boss: Sylvanus (`boss_z1_core` — `M15`, Tiers `1–10`)
* **Base Stats (Tier `1`):** `Lv. 19` | `11,500 HP` | `78 ATK` | `20% Armor` | `20% Magic Res`
* **Exponential Boss Tiers (`1–10`):** After defeating Tier 1, players may re-summon Sylvanus at **Tiers `2–10`** (`2^(T-1)` HP/ATK scaling -> `1x, 2x, 4x, 8x...`), awarding account-wide **Monolith Points** and higher `boss_rarity_bonus` ([`../GameplayFeatures/bestiary_monolith.md`](../GameplayFeatures/bestiary_monolith.md), [`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)).
* **Telegraphed 2D Platformer Mechanics:**
  * *Overgrowth Surge:* Floods the bottom floor with thorny vines for `5.0s`, forcing players onto upper one-way platforms.
  * *Sunbeam Sweep:* Sweeps a horizontal solar beam across the middle tier (`drop-through` or `double-jump` over).
  * *Heartwood Exposed (`<30%` HP):* Takes `+25%` increased damage while shedding Verdant Orbs.
* **First-Kill Account Unlocks:** **`UNLOCK_ZONE_2`** (Zone 2: Ironpeak Crags Mountain Pass; [`../data_ids.md`](../data_ids.md)).
* **Greater Augments (Independent Rolls, `10% / 1% / 0.1%` at Tier 1 → `100%` at Tier 10; [`../GameplayFeatures/cross_system_features.md`](../GameplayFeatures/cross_system_features.md)):**
  1. `aug_z1_boss_sylvanus_1` (**Anvil** — Field Auto-Salvage up to `Rare`).
  2. `aug_z1_boss_sylvanus_2` (**Crafting Bench** — Apprentice Automation `∞` Endless Synthesis).
  3. `aug_z1_boss_sylvanus_3` (**Brewing Cauldrons** — `∞` Craft Forever mode).
* **Drops:** Class-filtered base T1 gear with `boss_rarity_bonus` (Rare+ floor), `ess_z1_verdant`, and Gold.

---

## 5. Greenhollow Village NPC Cast & Field Guides
All town and field NPCs use `QuestGiverRules` `!`/`?` indicators, `QuestDialog`, and click-to-walk (`Interactable` + `InteractWalker`):

| NPC Name | Location | Station / Role | 1-Line Hook & Tutorial Gate |
| :--- | :--- | :--- | :--- |
| **Banker Odell** | `map_z1_town` | Account Bank (`bank_gold`) | Dry ledger-keeper who protects shared gear across every hero on the roster. |
| **Forgemaster Bram** | `map_z1_town` | **Crafting Bench** & Catalysts | Boisterous smith; assigns the **Orange** gather quest unlocking `UNLOCK_CRAFTING_BENCH` (uses `mat_copper_ore` + `mat_orchard_log`). |
| **Tinker Vesper** | `map_z1_town` | **Anvil** (MW, Gems, Salvage) | Meticulous tinker; assigns the **Orange** repair quest fixing the broken Anvil (`UNLOCK_ANVIL`). |
| **Apothecary Mira** | `map_z1_town` | **Brewing Cauldrons** & Potion Vendor | Warm herbalist selling flat-HP `pot_heal_t1`/`pot_heal_t2`; assigns the **Orange** gather-first tutorial (`UNLOCK_CAULDRON_TUTORIAL_DONE`). |
| **Scout Rowan** | `map_z1_town` | Quest Guide & Roster Mentor | Tracks mainline progress and introduces **Quick-Swap Roster** when Slot 2 unlocks at `Lv. 10` ([`../GameplayFeatures/roster_and_idle.md`](../GameplayFeatures/roster_and_idle.md)). |
| **Warden Tamsin** | `map_z1_m4` | Field Fork Guide | Explains the **permanent** North Canopy (Sylvanus) vs. South Hollow (Mining & Ironbark Goliath) split. |
| **Herald Corin** | `map_z1_m13` | Overlook Guide | Warns about Sylvanus on `M15` and points hunters toward the **Orange** account skill-point chain on `M14`. |

---

## 6. Bestiary Monolith, 24h Jump Quests & Bonus Nodes
* **Greenhollow Bestiary Monolith (`map_z1_town`):** Tracks account-wide per-mob kill tiers and Boss Tiers `1–10` for **Monolith Points** unlocking cumulative account-wide buffs ([`../GameplayFeatures/bestiary_monolith.md`](../GameplayFeatures/bestiary_monolith.md)).
* **24-Hour Jump Quests (`M3`, `M9`, `M12`):** Optional vertical jumping puzzles leading to Treasure Chests on a `24`-hour account cooldown ([`../GameplayFeatures/world_secrets.md`](../GameplayFeatures/world_secrets.md)).
* **Single-Tap Bonus Nodes (`M8`, `M10`):** Occasional **Rich Copper Vein** spawns giving `~60s` of Mining output in one instant tap before despawning, keeping Mining and Combat cleanly separated ([`../GameplayFeatures/world_secrets.md`](../GameplayFeatures/world_secrets.md)).

## 7. Zone 1 Quest Roster (`3` Colors — Orange / Yellow / Blue)
Quest persistence rules live in [`../GameplayFeatures/quests.md`](../GameplayFeatures/quests.md). Exact IDs and rewards live in `res://tools/gen_zone1_content.py`:
* **Orange Mainline (Account-Wide):** Town facility unlock/repair tutorials (`UNLOCK_CAULDRON_TUTORIAL_DONE`, `UNLOCK_CRAFTING_BENCH`, `UNLOCK_ANVIL`), Roster Slot 2 intro (`Lv. 10`), and Gatekeeper Finale (**Sylvanus** -> `UNLOCK_ZONE_2`).
* **Orange Non-Mainline Skill-Point Chain (`M14` Thornwall Bastion):** Zone 1's `1` account-wide skill-point chain, culminating in a **`3`-wave Corrupted Shrine ambush** (`+1 legacy_skill_points` for all heroes).
* **Yellow One-Offs (Per-Character):** e.g., `quest_z1_y1` (Stumpkin ambush), `quest_z1_y2` (Cauldron potion brew -> `3rd` Auto-Potion Belt slot), **`quest_z1_y3` (`M9`/`M10`, ~`50%–80%` Zone 1 progress -> pre-defined powerhouse helmet `item_z1_quest_helm`)**.
* **Blue Repeatables:** e.g., `quest_z1_b1` (Slimes), `quest_z1_b2` (Dewcaps), `quest_z1_b3` (Sprites).

---

## 8. Canonical `.tres` Definitions
Do not duplicate resource schemas here—read the actual typed scripts:
* `res://data/defs/MapDef.gd`
* `res://data/defs/EnemyDef.gd`
* `res://data/defs/QuestDef.gd`
* `res://data/defs/QuestObjectiveDef.gd`
* Generated `.tres` data is produced by `res://tools/gen_zone1_content.py` and maps by `res://tools/gen_zone1_maps.py`.
