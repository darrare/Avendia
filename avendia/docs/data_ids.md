> **Summary:** Canonical ID registry for materials, rare gathering drops, crafted reagents, Monster Catalysts, Zone Essences, Healing Draughts, `UnlockFlags`, top-level `SAVE_VERSION = 4` save keys, and the `res://data/defs/` directory map; read this whenever referencing item/material/flag IDs or save schemas across specs.
> **Code Touchpoints:** `res://data/defs/`, `res://data/models/`, `res://systems/progression/unlock_flags.gd`, `res://tools/`

# Canonical Data & ID Registry

*This file is the single source of truth for shared IDs and `MaterialStorage` sort order. Numerical tuning tables live inside `res://data/defs/` `.tres` templates—do not duplicate drop rates, costs, or recipes here.*

---

## 1. Material Storage Sort Order (`Category -> Tier`)
`MaterialStorage` is static, account-wide, unlimited per material type, and always displays entries in the following category order (within each category, ordered lowest tier to highest tier):

| Order | Category | Canonical IDs (Zone 1 Active) |
| :--- | :--- | :--- |
| `1` | **Herbs** | `mat_sunpetal` (Sunpetal), `mat_dewcap_shroom` (Dewcap Mushroom) |
| `2` | **Rare Herbs** | `mat_sunpetal_nectar` (Radiant Nectar — `M2`), `mat_dewcap_spore` (Dewcap Spore — `M5`) |
| `3` | **Logs** | `mat_orchard_log` (Orchard Log) |
| `4` | **Rare Timber / Sap** | `mat_amber_sap` (Golden Amber Sap) |
| `5` | **Ores** | `mat_copper_ore` (Copper Ore — smelts into Copper Bar in Zone 2) |
| `6` | **Gems & Fragments** | `mat_gem_fragment` (Gem Fragment); `gem_ruby_t1..t4` (`+Crit Chance`), `gem_topaz_t1..t4` (`+Crit DMG`), `gem_emerald_t1..t4` (`+Haste`), `gem_sapphire_t1..t4` (`+First Strike DMG`), `gem_amethyst_t1..t4` (`+COOLDOWN_REDUCTION`) |
| `7` | **Bars** | *(Zone 2+ smelting outputs, e.g., `mat_copper_bar`, `mat_iron_bar`)* |
| `8` | **Crafted Reagents** | `mat_herbal_resin` (Herbal Resin), `mat_treated_plank` (Treated Orchard Plank) |
| `9` | **Monster Drops** | `mat_slime_gel` (Slime Gel), `mat_spore_cap` (Spore Cap), `mat_heartwood_shard` (Heartwood Shard), `mat_pollen_dust` (Pollen Dust), `mat_amber_honey` (Amber Honey) |
| `10` | **Monster Catalysts** | `cat_mon_z1_gel_t1..t5`, `cat_mon_z1_spore_t1..t5`, `cat_mon_z1_wood_t1..t5`, `cat_mon_z1_pollen_t1..t5`, `cat_mon_z1_amber_t1..t5` *(one ID per Tier I–V, `t1..t5`; see [`GameplayFeatures/catalysts.md`](GameplayFeatures/catalysts.md))* |
| `11` | **Zone Essences (MW Cores)** | `ess_z1_verdant` (Verdant Essence, `+5`), `ess_z2_molten` (`+10`), `ess_z3_sky` (`+15`), `ess_z4_astral` (`+20`) |

*(Note: Rename/alias `cat_verdant_essence` -> `ess_z1_verdant` when generating `.tres` data to cleanly distinguish **Zone Essences / MW Cores** from **Monster Catalysts**.)*

---

## 2. Consumables & Healing Draughts (`PotionDef`)
* `pot_heal_t1` — Minor Healing Draught (`+60` flat HP, `3.0s` CD)
* `pot_heal_t2` — Greater Healing Draught (`+180` flat HP, `3.0s` CD)
* `pot_might_1` / `pot_might_2` — Might Draught I / II (`+12` / `+30` flat ATK)
* `pot_swift_1` / `pot_swift_2` — Swiftness Draught I / II (`+8%` / `+16%` Haste)
* `pot_insight_1` / `pot_insight_2` — Insight Tonic I / II (`+10%` / `+20%` EXP Gain)
* `pot_forage_1` / `pot_forage_2` — Forager's Cordial I / II (`+12%` / `+25%` Gathering Speed)
* `pot_luck_t1` — Four-Leaf Tincture (`+15` Luck)

*(Full durations, vendor prices, and brew costs live in [`GameplayFeatures/cauldron.md`](GameplayFeatures/cauldron.md) and [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md).)*

---

## 3. Account `UnlockFlags` (`res://systems/progression/unlock_flags.gd`)
| GDScript Constant | String Literal | Granted By |
| :--- | :--- | :--- |
| `UNLOCK_ZONE_0_COMPLETE` | `&"UNLOCK_ZONE_0_COMPLETE"` | Completing Zone 0 `map_z0_m5` mini-boss ([`Zones/zone_0.md`](Zones/zone_0.md)) |
| `BAG` | `&"UNLOCK_BAG"` | Zone 0 `map_z0_m4` |
| `SKILL_TREE` | `&"UNLOCK_SKILL_TREE"` | Zone 0 `map_z0_m4` |
| `AUTO_MODE` | `&"UNLOCK_AUTO_MODE"` | Zone 0 `map_z0_m4` |
| `POTION_BELT` | `&"UNLOCK_POTION_BELT"` | Zone 0 `map_z0_m2` |
| `WORLD_MAP` | `&"UNLOCK_WORLD_MAP"` | Zone 0 `map_z0_m5` |
| `CAULDRON_BAY_1` | `&"UNLOCK_CAULDRON_1"` | Zone 1 Greenhollow Cauldron gather tutorial |
| `CAULDRON_TUTORIAL_DONE` | `&"UNLOCK_CAULDRON_TUTORIAL_DONE"` | Completing first guided Cauldron brew |
| `CRAFTING_BENCH` | `&"UNLOCK_CRAFTING_BENCH"` | Zone 1 Crafting Bench unlock quest |
| `ANVIL` | `&"UNLOCK_ANVIL"` | Zone 1 Anvil repair tutorial quest |
| `ZONE_2` | `&"UNLOCK_ZONE_2"` | Defeating Sylvanus (`boss_z1_core`) |

---

## 4. Top-Level `SAVE_VERSION = 4` Save Key Map
Single glance reference for `to_dict()` / `from_dict()` root keys across `AccountData` / `AccountSaveData` and `CharacterData`:

| Scope | Key | Type | Defining Spec |
| :--- | :--- | :--- | :--- |
| **Account** | `roster` (`unlocked_slots`, `active_character_index`, characters) | `RosterData` | [`GameplayFeatures/roster_and_idle.md`](GameplayFeatures/roster_and_idle.md) |
| **Account** | `bank` (`96` slots, **unlimited stack size**, `locked_slots: Array[int]`) | `ItemBag` | [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) |
| **Account** | `bank_gold` | `int` | [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) |
| **Account** | `stack_limit` *(ItemBag only; fixed `50`)* | `int` | [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) |
| **Account** | `material_storage` | `MaterialStorage` | [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) |
| **Account** | `anvil` (`unlocked`, `anvil_level`, `anvil_exp`, `upgrades`) | `Dictionary` | [`GameplayFeatures/anvil.md`](GameplayFeatures/anvil.md) |
| **Account** | `crafting_bench` (`unlocked`, `craftsmanship_level`, `craftsmanship_exp`, `upgrades`, `synthesis_queue`, `output_bin`, `last_tick_utc`, `last_checked_utc`, `catchup_summary`) | `Dictionary` | [`GameplayFeatures/crafting_bench.md`](GameplayFeatures/crafting_bench.md) |
| **Account** | `cauldron` (`unlocked`, `alchemy_level`, `alchemy_exp`, `upgrades`, `bays`, `presets`, `last_tick_utc`, `last_checked_utc`, `catchup_summary`) | `Dictionary` | [`GameplayFeatures/cauldron.md`](GameplayFeatures/cauldron.md) |
| **Account** | `unlocked_augments` | `Array[StringName]` | [`GameplayFeatures/cross_system_features.md`](GameplayFeatures/cross_system_features.md) |
| **Account** | `loot_filter_max_rarity` (`-1`..`2`) | `int` | [`GameplayFeatures/cross_system_features.md`](GameplayFeatures/cross_system_features.md) |
| **Account** | `boss_tiers_unlocked` (`1..10`) | `Dictionary[StringName, int]` | [`GameplayFeatures/bestiary_monolith.md`](GameplayFeatures/bestiary_monolith.md) |
| **Account** | `boss_highest_tiers` (`0..10`) | `Dictionary[StringName, int]` | [`GameplayFeatures/bestiary_monolith.md`](GameplayFeatures/bestiary_monolith.md) |
| **Account** | `quest_store` (Orange quests, `legacy_skill_points`) | `QuestProgressStore` | [`GameplayFeatures/quests.md`](GameplayFeatures/quests.md) |
| **Account** | `unlock_flags` | `Array[StringName]` | [`data_ids.md`](data_ids.md) |
| **Account** | `bestiary_kills` | `Dictionary[StringName, int]` | [`GameplayFeatures/bestiary_monolith.md`](GameplayFeatures/bestiary_monolith.md) |
| **Account** | `monolith_points` | `int` | [`GameplayFeatures/bestiary_monolith.md`](GameplayFeatures/bestiary_monolith.md) |
| **Account** | `world_secret_cooldowns` | `Dictionary[StringName, int]` | [`GameplayFeatures/world_secrets.md`](GameplayFeatures/world_secrets.md) |
| **Character** | `bag` (`48` slots, `locked_slots: Array[int]`) | `ItemBag` | [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) |
| **Character** | `gold` | `int` | [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) |
| **Character** | `equipment` (`10` paper-doll slots) | `Dictionary[StringName, ItemInstance]` | [`GameplayFeatures/items_and_loot.md`](GameplayFeatures/items_and_loot.md) |
| **Character** | `potion_belt`, `heal_slot_id`, `heal_slot_count`, `auto_heal_threshold` | `Array` / `StringName` / `int` / `float` | [`GameplayFeatures/bank_and_potions.md`](GameplayFeatures/bank_and_potions.md) |
| **Character** | `quest_log` (Yellow / Blue quests) | `QuestLog` | [`GameplayFeatures/quests.md`](GameplayFeatures/quests.md) |
| **Character** | `map_kill_counts` *(per-character gate progress)* | `Dictionary[StringName, int]` | [`GameplayFeatures/bestiary_monolith.md`](GameplayFeatures/bestiary_monolith.md) |
| **Character** | `last_activity_focus`, `last_active_utc`, `last_verified_utc`, `auto_workflow` | `StringName` / `int` / `AutoWorkflow` | [`GameplayFeatures/roster_and_idle.md`](GameplayFeatures/roster_and_idle.md) |

*(Note: `AccountData.bag` and `AccountData.gold` are strictly runtime proxies pointing to the currently active `CharacterData`.)*

---

## 5. `res://data/defs/` Directory & `.tres` Naming Map
Numerical tuning tables live canonically inside these read-only `.tres` directories (never duplicated in markdown prose). These files are produced by the `res://tools/gen_*.py` generators (`gen_zone1_content.py`, `gen_zone1_maps.py`, `gen_class_trees.py`) and are **never hand-edited** — edit the generator tables and re-run:

| Resource Script (`res://data/defs/`) | Folder | Filename Prefix / Convention |
| :--- | :--- | :--- |
| `ClassJobDef.gd` | `res://data/defs/classes/` | `class_<archetype>.tres` |
| `SkillDef.gd` | `res://data/defs/skills/` | `skill_<class>_<name>.tres` |
| `SkillNodeDef.gd` | `res://data/defs/skill_nodes/` | `<root\|mod\|mile\|node>_<class>_<name>.tres` |
| `ItemDef.gd` | `res://data/defs/items/` | `item_z<n>_<name>.tres` |
| `AffixDef.gd` | `res://data/defs/affixes/standard/`, `legendary/` | `affix_<stat>.tres`, `leg_<scope>_<name>.tres` |
| `MaterialDef.gd` | `res://data/defs/materials/` | `mat_<name>.tres`, `gem_<name>.tres`, `cat_mon_z<n>_<family>_t<1..5>.tres`, `ess_z<n>_<name>.tres` |
| `PotionDef.gd` | `res://data/defs/potions/` | `pot_<type>_t<n>.tres` |
| `BrewRecipeDef.gd` | `res://data/defs/recipes/` | `brew_<output>.tres`, `transmute_<output>.tres` |
| `EnemyDef.gd` | `res://data/defs/enemies/` | `enemy_z<n>_<name>.tres`, `boss_z<n>_<name>.tres` |
| `MapDef.gd` | `res://data/defs/maps/` | `map_z<n>_<id>.tres` |
| `QuestDef.gd` / `QuestObjectiveDef.gd` | `res://data/defs/quests/` | `quest_z<n>_<o\|y\|b><num>.tres` |
