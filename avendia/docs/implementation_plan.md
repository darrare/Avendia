> **Summary:** Phased implementation plan (Phases 0-9) for bringing the codebase in line with the canonical docs and building the Zone 0 -> Zone 1 vertical slice; read this to see build order, the files each phase touches, and how each phase is verified.
> **Code Touchpoints:** `res://autoloads/`, `res://data/defs/`, `res://data/models/`, `res://entities/`, `res://systems/`, `res://ui/`, `res://maps/`, `res://tools/`

# Plan: Bring Avendia codebase to the Zone 1 vertical slice (new canonical docs)

## Context
`CLAUDE.md` + `docs/` were replaced with new canonical specs. The code is still on the old "Phase 5A" design: linear 6-map Zone 1, Teal quests, `UNLOCK_SKILL_N` hotbar gating, crafting on the Anvil, invested-material salvage, 4 roster slots, Execute affixes, old item/enemy/potion IDs, no Zone 0, no bosses/Bench/Monolith/secrets. Goal: align data, models and systems to the docs and build the full Zone 0 → Zone 1 (Town + M1–M15 + 2 mini-bosses + Sylvanus) slice. Graybox only.

**Decisions made (docs already updated to match):**
- **Folders:** Shared systems go in the folders `CLAUDE.md` already allows, not the `systems/loot/` and `systems/stations/` paths named in `cross_system_features.md`. `StationUpgradeRules` → `systems/town_facilities/`, `BossAugmentRules`/`LootGenerator` → `systems/items/`, `GroundLootItem` → extend `entities/drops/ground_drop.gd`. I'll fix the doc's paths.
- **Catalyst tier IDs:** one ID per tier, `cat_mon_z1_<family>_t1..t5` (same pattern as `gem_*_t1..t4`). I'll note this in `data_ids.md`.
- **Old saves:** `SAVE_VERSION` stays `4`, but the schema changes. `from_dict` falls back to defaults for missing keys. Existing dev saves should be wiped once (F4 debug panel → Wipe Save & New Game).
- **Data source:** The generators stay the source of truth for `.tres` data. Hand-edited `.tres` files are regenerated or deleted.

---

## Phase 0: IDs, defs and generators (data foundation) — ✅ COMPLETE
- `systems/progression/unlock_flags.gd`: remove `SKILL_SLOT_1..4` and `ROSTER_SLOT_2`; add `UNLOCK_ZONE_0_COMPLETE` and `CRAFTING_BENCH`. Purge their uses in the HUD, `skill_controller`, `tutorial_rules` and `quest_rules`.
- `systems/core/stat_ids.gd`: remove `EXECUTE_DMG`; add `FIRST_STRIKE_DMG`, `COOLDOWN_REDUCTION`, `DROP_RATE` (replaces `RARE_DROP_PCT`) and `DROP_RARITY`.
- Def schemas:
  - `MaterialDef`: the 11 categories from `data_ids.md`, plus `catalyst_tier`, `stat_family` and `target_affix_ids`.
  - `ItemDef`: add `acquisition_mode` (CRAFT/DROP/BOTH/QUEST).
  - `EnemyDef`: base-item `loot_table`, `monster_drop_id`, `behaviors: Array[StringName]`, `is_boss`, `boss_rarity_bonus`, `rarity_floor`.
  - `MapDef`: add `zone_id` usage, `gate_map_id`, `gate_kills`.
  - `SkillNodeDef`: `node_type` values ROOT_SKILL / ACTIVE_SKILL / MODIFIER / STAT_BRIDGE / MILESTONE, plus `job_tier`, `unlocks_skill_id`, `prerequisites` and `graph_pos`.
  - `AffixDef`: slot eligibility per the affix table.
  - New `MonolithRewardDef`.
- Rewrite `tools/gen_zone1_content.py` (and add Zone 0 sections) to emit:
  - **Materials:** the full registry, including `mat_spore_cap`, `mat_heartwood_shard`, the rare herbs/sap, `mat_gem_fragment`, 20 gems, 25 catalysts and `ess_z1_verdant`. Delete `cat_verdant_essence` and `mat_copper_flux`.
  - **Potions:** `pot_might/swift/insight/forage_1..2` and `pot_luck_t1`. Delete the `pot_atk/exp/gather_*` files.
  - **Affixes:** add `affix_first_strike`, `affix_cdr` and `affix_drop_rarity`; rename `leg_univ_execute` → `leg_univ_first_strike`; delete `affix_exec_dmg`.
  - **Items:** the Zone 1 roster (craft-only copper set, quest helm, 7 chase items, core set); delete `item_z1_helm`, `item_z1_gloves` and `item_z1_offhand_shield`.
  - **Enemies:** 9 Zone 1 enemies, 3 Zone 1 bosses and `enemy_z0_*` / `boss_z0_elite`.
  - **Maps:** `map_z0_m1..m5`, plus town and M1–M15 wired as the branching tree.
  - **Recipes:** the Cauldron matrix plus Bench synthesis recipes.
- New `tools/gen_class_trees.py`: emits 2 × 44-node Tab 1 webs, plus skill `.tres` files aligned to `warrior.md` / `mage.md`. Delete `skill_warrior_banner`, `skill_mage_siphon` and the old `mod_*` / `pas_*` nodes that are no longer in the docs.
- Update `systems/items/item_catalog.gd`, `systems/core/map_catalog.gd` and `systems/town_facilities/recipe_catalog.gd` for new folders and IDs.
- **Phase 0 completion notes:**
  - Generators (`gen_common.py`, `gen_zone1_content.py`, `gen_class_trees.py`) own `materials/ potions/ affixes/ items/ enemies/ maps/ quests/ recipes/ monolith/ classes/ skills/ skill_nodes/` and delete stale `.tres`. Numbers the specs leave open are tagged `ASSUMPTION` in the generator.
  - Recipe IDs are file stems: `brew_*`, `transmute_*`, `synth_*` (`rec_*` / `trans_*` in `cauldron.md` are aliases). Catalysts are one id per tier: `cat_mon_z1_<family>_t1..t5`.
  - Transitional, resolved in later phases: `skill_tree_canvas` bridge rows are disabled (Phase 2 canvas); hotbar slots unlock from ACTIVE_SKILL nodes until Phase 2 adds `equipped_skills`; roster UI stays hidden until `roster.slots_unlocked >= 2` (Phase 1 adds the Lv. 10 unlock); `DerivedStats.rare_drop_chance` keeps its name until Phase 2; old zone map scenes remain until Phases 4/5, and teleporting to an unbuilt map shows "not built yet"; quests keep the old table minus retired flags until Phase 7. Wipe dev saves.
  - Verified: stale-ID grep clean, 339 defs load headless with zero errors, Godot run shows no parse errors and no new `untyped_declaration` / `unsafe_*` warnings from Phase 0 files (remaining warnings are in untouched files).

## Phase 1: Save models (SAVE_VERSION 4 key map) — ✅ COMPLETE
- `data/models/AccountData.gd` / `AccountSaveData.gd`:
  - Rename: `storage` → `material_storage`, `augments` → `unlocked_augments`, `quests` → `quest_store` (`QuestProgressStore`).
  - Add: `unlock_flags`, `anvil`, `crafting_bench`, `cauldron`, `loot_filter_max_rarity`, `boss_tiers_unlocked`, `boss_highest_tiers`, `bestiary_kills`, `monolith_points` and `world_secret_cooldowns`.
  - Remove `salvage_refund_rate`.
- `CharacterData.gd`:
  - Rename: `map_kills` → `map_kill_counts`, `auto_focus` → `last_activity_focus`, `yellow` → `quest_log` (`QuestLog`).
  - Add: `auto_workflow`, `last_verified_utc`, `heal_slot_id` / `heal_slot_count`, and `auto_heal_threshold` defaulting to 0.40.
  - `auto_enabled` is never persisted. New characters spawn in `map_z1_town` once `UNLOCK_ZONE_0_COMPLETE` is set.
- `ItemInstance.gd`: add `zone_tier`, `mw_rerolls_used`, `affix_milestone_bonus: Array[float]`, `socket_count` and `socketed_gems`; rename `forge_surge_affixes`.
- `RosterData.gd`: `MAX_SLOTS = 8`; slots unlock when any character reaches Lv. 10/20/…/70; save keys become `unlocked_slots` and `active_character_index`.
- `ItemBag.gd`: `locked_slots`, a deterministic Sort that skips locked slots, a 50-item bag stack limit and an unlimited bank stack.
- `MaterialStorage.gd`: fixed Category → Tier sort; refuses non-materials.
- `autoloads/SaveManager.gd` / `AccountManager.gd`: wire the new keys; the `bag`/`gold` proxies stay as they are.
- **Phase 1 completion notes:**
  - Quest state split: account `quest_store` (`QuestProgressStore`: Orange quests, `legacy_skill_points`, `tutorials_seen`) and per-character `quest_log` (`QuestLog`: Yellow store, Blue kill bank, tracker pins). `UnlockFlags` live in `AccountData.unlock_flags` (`has_flag` / `grant_flag`); `AccountData.active_quest_log` proxies the active character's log.
  - New models: `AnvilData`, `CraftingBenchData`; `CauldronData` gained the persisted `unlocked` / `alchemy_*` / `upgrades` / `presets` / `last_checked_utc` / `catchup_summary` keys (its 3-bay queue is transitional until Phase 6).
  - `ItemBag`: slot layout for `locked_slots` = gear in order, then one index per distinct stack id. `stack_limit` 50 (bag) / 0 = unlimited (bank, forced by `configure_as_bank()`); a stack over the limit uses several capacity slots; `sort_unlocked()` keeps locked slots in place; `add_stack_partial()` / `get_stack_room()` prepared for Phase 3 partial pickup. `MaterialStorage.add()` now returns `false` for non-materials.
  - `RosterData`: `unlocked_slots` / `active_character_index` (renamed everywhere), `MAX_SLOTS = 8`, `sync_unlocked_slots()` is called on level-up (`ExperienceRules`, `PlayerCombatState.set_level`) via `AccountManager.refresh_roster_slots()`. `CharacterData` collapses the two custom workflows into one `auto_workflow`.
  - `ItemInstance`: `socketed_gem_ids` renamed `socketed_gems` (per `anvil.md`); `masterwork_level` and `invested_materials` kept (per `items_and_loot.md`). `affix_milestone_bonus` is already folded into `get_affix_value()`.
  - Transitional: `SalvageRules.TRANSITIONAL_REFUND_RATE` replaces the removed `salvage_refund_rate` until the Phase 3 scrap table. New characters spawn via `MapCatalog.get_start_map_id()` (town after Zone 0; Zone 0 entry once its scenes exist, else town).
  - Verified: headless test (save round-trip identical, root keys match `data_ids.md` §4, removed keys gone, Sort skips locked slots, locks follow items, 50 stack limit / unlimited bank, MaterialStorage refuses non-materials, Lv. 10 unlocks slot 2) — 0 failures. Godot run: no parse errors, no new warnings. Wipe dev saves (F4 debug panel → Wipe Save & New Game).

## Phase 2: Combat math and classes — ✅ COMPLETE
- `autoloads/CombatCalculator.gd` and `systems/combat/derived_stats.gd`:
  - ATK = stat-driven Physical/Magical ATK + `WEAPON_ATK` + flat ATK.
  - +3 core points per level.
  - `FIRST_STRIKE_DMG` applies above 80% HP; `COOLDOWN_REDUCTION` is separate from `HASTE`.
  - `DROP_RATE` from INT.
  - Mega-crit check.
  - New `simulate_equip_delta()` returns Δ Effective DMG %, Δ Effective DEF % and the full stat diff.
- Skill behaviors (`systems/combat/skills/warrior|mage/`): match the doc numbers. Implement 9 modifiers + 3 milestones per class, read from `params`. Remove the Banner/Siphon/Execute/Deflect/Barrier paths.
- `systems/progression/skill_tree_rules.gd` + `data/models/SpecLoadout.gd`:
  - 1-point nodes, exclusive groups, Tab 2/3 gates (Lv. 20 + 20 points / Lv. 40 + 40 points).
  - 1 Basic skill + 4 hotbar slots, filled from unlocked ACTIVE nodes.
  - `equipped_skills` per loadout; respec and loadout swaps are locked during boss fights.
- `ui/skill_tree/`: 3-tab web canvas driven by `graph_pos`, and tooltips showing live min/max damage.
- `project.godot` InputMap: Basic = Shift, Skill 1 = Ctrl, Skill 2 = X, Skill 3 = A, Skill 4 = D, Jump = Alt/Space, Heal = H. Remove any character-switch hotkeys.
- **Phase 2 completion notes:**
  - ATK = `(level base + WEAPON_ATK + FLAT_ATK + 0.25 x STR/INT) x (1 + % ATK)`; `DerivedStats.physical_attack` / `magical_attack` / `get_attack()` replace the old damage multipliers. `rare_drop_chance` is now `drop_rate` (INT + DROP_RATE); `drop_rarity`, `cooldown_reduction` and `first_strike_dmg` added. Cooldowns combine Haste and Cooldown Reduction multiplicatively; crit chance is capped at 200%. Bloodlust and Blade Wall (`REFLECT_MITIGATED_PCT`) removed.
  - +3 Core Stat Points per level: `CharacterData.core_points_spent` (saved), allocation buttons in the equipment tab. The Lv. 20 EXP cap is gone (no hard level cap).
  - `CombatCalculator.simulate_equip_delta(combat, slot, item)` returns `damage_pct`, `defense_pct` and `stat_diff` (weights `EQUIP_*` are ASSUMPTIONS). Phase 3's compare panel consumes it.
  - All 9 modifiers + 3 milestones per class are implemented (milestones live in `PlayerCombatState`; Bleed = `entities/effects/bleed_effect.gd`, taunt decoy = `arcane_decoy.gd`). Tuning gaps are marked ASSUMPTION in code (Razor Gale blade height, Cadence buff window, equip weights).
  - `SpecLoadout.equipped_skills` (5 slots) per loadout; new skills auto-place in class order, `SkillTreeRules.equip_skill` / `unequip_skill` / Tab 2/3 gates (Lv. 20 + 20 pts / Lv. 40 + 40 pts) with refund protection. `SkillController` rebuilds only changed slots. Mobility legendaries key off the skill param `mobility`.
  - UI: 3-tab web canvas (`graph_pos`; Tabs 2/3 show placeholders until their nodes exist), hotbar strip, live min/max damage tooltips on the tree and HUD hotbar (`ui/skill_tree/skill_tooltip.gd`); empty hotbar slots shown.
  - InputMap already matched the spec (Shift / Ctrl / X / A / D / Alt+Space / H, no character-switch keys).
  - Verified: headless test (ATK, core points, equip/swap/boss lock, tab gates, save round-trip + migration, all milestones, simulate_equip_delta, crit cap) 0 failures; project runs with no parse errors and no new warnings from Phase 2 files. Wipe dev saves is still recommended. Not yet verified by hand in-game: skill visuals of the new modifiers.

## Phase 3: Items, loot, inventory and potions — ✅ COMPLETE
- `systems/items/loot_roller.gd` / `loot_table.gd` (+ new `loot_generator.gd`):
  - Drop check × (1 + DROP_RATE).
  - Top-down rarity from R, with boss bonuses and rarity floors.
  - Luck-shifted Irwin–Hall percentile; affix counts by rarity; Legendary efficiency affixes are drop-only.
  - Class filter.
  - Loot filter + Field Auto-Salvage.
- `systems/crafting/salvage_rules.gd`: zone-based scrap table instead of invested-material refunds.
- `entities/drops/ground_drop.gd`: flies to the player; consolidated stacks with partial pickup.
- `ui/inventory/`:
  - 4/4/2 paper doll with slot-match highlight.
  - Compare panel using `simulate_equip_delta`.
  - Sort/Lock and Deposit All in the bag.
  - Remove crafting from `anvil_tab.gd`.
- `ui/town/bank_panel.gd` mirrors the bag's Sort/Lock + `bank_gold`.
- `systems/items/potion_belt_rules.gd` + `ui/hud/potion_belt_view.gd`:
  - HEAL slot gives flat HP with a 3 s cooldown, the `H` key and a 40% auto-heal threshold.
  - Rank I + II potions stack.
  - 3rd belt slot via `quest_z1_y2`.
  - Bank pull at Alchemy Lv. 11.

- **Phase 3 completion notes:**
  - New `LootContext` + `LootGenerator` (`systems/items/`): drop check x (1 + DROP_RATE), top-down rarity from R = DROP_RARITY + `boss_rarity_bonus` (+ per tier) with `rarity_floor`, Luck percentile, class filter, drop-only/both gating, and the account Loot Filter / Field Auto-Salvage pipeline (`filter_drops`, wired into live kills, dummies and the offline simulator; `OfflineReport.auto_salvaged`). `LootTable.roll_enemy` moved to `LootGenerator.roll_enemy`; `LootRoller.roll_drop` removed. Items now stamp `zone_tier` and can roll innate sockets (ASSUMPTION 5% / 1%).
  - `SalvageRules`: zone scrap table (ASSUMPTION numbers, see `anvil.md`), Mastery / `anvil_salvage_yield` multipliers, Legendary guaranteed Zone Essence, Rare/Epic essence chance, craft-cost cap, locked-slot immunity, `bulk_salvage`, Anvil Mastery EXP via `AnvilData.add_exp`. The invested-materials refund is gone (`invested_materials` is still saved).
  - `LootPayload.collect` partial pickup (stacks take `min(amount, room)` and stay on the ground); `GroundDrop.spawn_consolidated` = one ground stack per item id for station overflow (Phase 6 callers).
  - Inventory: slot-match highlight both ways, compare panel from `simulate_equip_delta` (Δ Damage %, Δ Defense %, full stat diff), acquisition tag, Sort + per-slot Lock (details pane) + Loot Filter dropdown + Deposit All (skips locked stacks); bag stacks render in bag order so cell position = lock index. Crafting UI removed from `anvil_tab.gd` (and `craft_recipe` / recipe selection) - gear can't be created in the UI until the Phase 6 Crafting Bench; `CraftingRules` is kept and still uses the transitional Bench rarity table.
  - `BankPanel`: Sort per side, right-click / double-click Lock, `bank_gold` shown.
  - Potions: dedicated HEAL slot (`heal_slot_id/count`, `H`, 3 s cooldown, 40% auto-heal threshold) in combat, HUD and inventory; `PotionBeltSlot.reserve` lets Rank I + II of a family share a slot; 3rd belt slot is no longer sold: `quest_z1_y2` grants it (generator moved `belt=True` from y3); Alchemy Lv. 11 belt refills pull from the bank (`PotionBeltRules.pull_from_bank`).
  - Verified: headless unit + integration tests (rarity table at R=0/100, floors, boss R, class filter, scrap invariants, locks, filter / auto-salvage, partial pickup, consolidation, rank stacking, heal, round trips) 0 failures; Godot run shows no new warnings (remaining warnings are in untouched files). Wipe dev saves is still recommended.

## Phase 4: Zone 0 Trial Grounds and boss framework — ✅ COMPLETE
- Extend `tools/gen_zone1_maps.py` (or `gen_map.py`) to emit `maps/zone0/m1..m5`. M4 has its entrance far below the exit.
- `entities/enemies/`: reuse `training_dummy`; add the `enemy_z0_slime` and `enemy_z0_crawler` defs.
- New `entities/bosses/boss_base.gd` / `.tscn`: telegraph and phase framework, tier scaling hook, `Visuals` node. `boss_z0_elite` gets a 1.5 s slam and the loot explosion.
- Zone 0 guide NPCs + Orange tutorial quests grant `POTION_BELT` (M2), `BAG` / `SKILL_TREE` / `AUTO_MODE` (M4) and `ZONE_0_COMPLETE` + `WORLD_MAP` (M5), then warp to town.
- `map_catalog.gd` routing: new accounts start at `map_z0_m1`. After completion Zone 0 is locked on the world map and new characters start in town. Retarget `maps/tutorial_director.gd`.

- **Phase 4 completion notes:**
  - `tools/gen_zone1_maps.py` now also emits `maps/zone0/m1..m5` (dummies, bosses, high-tier portals). M4's entrance is the west ground portal; the exit portal sits on the tier-9 ledge. Zone 0 quests (`quest_z0_o1..o5`, Orange, offered by `npc_z0_instructor/healer/gatherer/pathfinder/herald`) are emitted by `gen_zone1_content.py` into `quests/zone0/`; the slime's `pot_heal_t1` chance is 0.5 so the HEAL-slot objective cannot stall.
  - Flags: belt on accepting the M2 quest; **Bag on accepting the M3 quest** (so "Deposit All" is reachable there; also re-granted at M4) plus Skill Tree + Auto Mode at M4; `ZONE_0_COMPLETE` + `WORLD_MAP` when the Herald takes the hand-in, which warps to `map_z1_town` after 2.5 s.
  - `entities/bosses/boss_base.gd/.tscn` + `boss_visuals.gd`: telegraph -> strike -> recover loop, `phase_thresholds`, overridable `_choose_attack/_get_windup/_get_telegraph_area/_strike`, `setup(def, tier)` with HP/ATK `<< (T-1)` in 64-bit ints, engagement sets `Player.boss_fight_active`. Only `DelayedSlam` (1.5 s) is implemented. `GameWorld._on_boss_defeated` does the loot explosion (8 gold coins + def loot with +25 rarity bonus / Uncommon floor) and reports `BOSS` / `KILL`.
  - Zone 0 dummies have 150 HP, drop nothing and report `KILL training_dummy`. `GatherTable` knows `node_z0_herb/tree/ore` (rare rolls are ASSUMPTION 10-12%; the ore's rare is a Gem Fragment or a T1 gem). Dying in Zone 0 respawns on the same map and resets the boss.
  - Routing: new accounts start on `map_z0_m1`; `QuestRules.get_map_lock_reason` seals Zone 0 once `ZONE_0_COMPLETE` is set, and the World Map hides it. `TutorialDirector` fires `talk_npc` on `map_z0_m1`.
  - Verified: both generators re-run clean; headless editor import registers the new classes; the game boots with no parse errors and no new warnings from Phase 4 files (remaining warnings are in untouched files). Not yet verified by hand in-game: the full M1 -> M5 playthrough, the boss slam feel and gather yields. Wipe dev saves.

## Phase 5: Zone 1 world (Town + M1–M15) and enemies
- `tools/gen_zone1_maps.py`:
  - 16 vertical maps on the non-merging tree.
  - Sanctuary platforms for the 4 gather nodes (M2, M3, M5, M6).
  - Bounce mushrooms and updrafts on the North branch; cavern layouts on the South.
  - Jump-quest chest perches (M3, M9, M12) and a boss arena on M11/M12/M15.
- New world entities in `entities/world/`: `bounce_pad.gd`, `updraft.gd`, `jump_chest.gd` (24 h `world_secret_cooldowns` via GameClock).
- Bonus `entities/nodes/` variant: Rich Copper Vein, a single tap worth ~60 s of yield, spawned on M8 and M10.
- Composable enemy behaviors (new folder `entities/enemies/behaviors/`): JumpMover, FlyChaseMover, ProjectileAttacker, FrontalGuard, DelayedSlam, DashBlink, LungeAmbush, HoverDive. A generic `enemy.tscn` builds itself from `EnemyDef.behaviors` and replaces `zone1/meadow_enemy`.
- Each kill increments `map_kill_counts` (per character) and `bestiary_kills` (account). The M4 → M5/M6 gate needs 25 per-character kills.
- `ui/world_map/world_map_panel.gd`: node-graph tree with branches and Quick-Teleport.
- `systems/items/gather_table.gd`: per-node base + rare drops (Copper gives Gem Fragment + T1 gems), and STR/DEX/INT/WIS gather roles.

## Phase 6: Town stations (Bench, Anvil, Cauldron) and shared framework
- New `systems/town_facilities/station_upgrade_rules.gd`: piecewise Rank 1–1,000 costs, 95% log discount clamped to ≥ 1, mastery XP `100·L^1.65`.
- Shared `ui/town/` widgets: Catch-Up Banner (≥ 60 s), Augment Sigil Bar, ★ max-roll text.
- **Crafting Bench** (new `systems/crafting/crafting_bench_rules.gd`, `ui/town/crafting_bench_panel.gd`, station + Forgemaster Bram):
  - Forge tab: floor/ceiling clamp, catalyst slots with the family lock, Forge Surge ★, Forge x1/x5/x10 gated by free bag slots.
  - Synthesis tab: queue capped at 15 min, output bin, catalysts T1–V and gems T3–4.
  - Craftsmanship Mastery and 7 upgrade tracks.
- **Anvil** (rewrite `masterwork_rules.gd`, new `ui/town/anvil_panel.gd`, Tinker Vesper):
  - Masterwork +1–20 using band reagents × `2^((L-1)%5)`.
  - Essence milestones roll 15–25% (★ at 25%), with a Keep Current / Take New reroll.
  - 2-socket gems with Punch and free unsocket.
  - Salvage Hammer + Bulk salvage, Anvil Mastery and 6 upgrade tracks.
- **Cauldron** (rewrite `cauldron_rules.gd`, `CauldronData` / `CauldronBay`, `ui/town/cauldron_panel.gd`):
  - 10 bays with finite escrow and ∞ bottleneck-wave mode.
  - Presets, Multi-Brew, fixed-ratio Transmute tab at Lv. 10.
  - Alchemy Mastery, 5 upgrade tracks, Mira's vendor (`vendor_panel.gd`).
- `autoloads/GameClock.gd`: ticks synthesis and cauldrons from real elapsed UTC and fills `catchup_summary`.

## Phase 7: Quests, NPC cast, Monolith and the M14 chain
- Rewrite the QUESTS table in the generator using only 3 colors (drop TEAL; add `is_mainline`):
  - Orange: Cauldron / Bench / Anvil tutorials, Roster Slot 2 intro (Lv. 10), the M14 skill-point chain and the Sylvanus finale.
  - Yellow: y1–y3, with the helm reward on y3.
  - Blue: b1–b3.
- Update `quest_rules.gd`, `quest_giver_rules.gd` and `QuestProgressStore` / `QuestLog`: account-wide vs per-character scopes and `legacy_skill_points`.
- NPC cast replaces Hal/Tobin/Wren/Elm in the town and field scenes: Odell, Bram, Vesper, Mira, Rowan, Tamsin (M4) and Corin (M13).
- M14 Corrupted Shrine 3-wave ambush (`entities/world/shrine_ambush.gd`).
- Bestiary Monolith: new `systems/progression/monolith_rules.gd`, `ui/town/monolith_panel.gd` and a town Interactable. Kill tiers → points → reward ladder, fed into CombatCalculator as a stat source.

## Phase 8: Bosses
- Built on `entities/bosses/boss_base`:
  - Suncrest Moth (M11): hover-dive + dust bursts.
  - Ironbark Goliath (M12): ground-pound + root sweep.
  - Sylvanus (M15): Overgrowth Surge, Sunbeam Sweep, Heartwood Exposed below 30% HP.
- Tier 1–10 summon UI with HP/ATK × `2^(T-1)` (64-bit ints); updates `boss_tiers_unlocked` / `boss_highest_tiers` and awards first-clear Monolith points.
- `systems/items/boss_augment_rules.gd`: Greater Augments roll independently on the exponential tier curve; owned augments never drop again; Lesser Augment hook only.
- Chase drops + `ess_z1_verdant`; first Sylvanus kill grants `UNLOCK_ZONE_2`.

## Phase 9: Roster, Auto, offline and death (audit and alignment)
- `ui/roster/`: collapsible Quick-Swap bar with 8 slots and no hotkeys.
- Auto Mode (`systems/ai_workflow/`):
  - Always starts OFF on login and character switch.
  - Follows last-activity focus; the target-platform rule is enforced.
  - Touch buttons hide while Auto is on.
- `systems/offline_gains/offline_simulator.gd`:
  - 10% rate, 24 h cap, rollback-safe UTC.
  - Belt consumption, Field Auto-Salvage, class-filtered loot.
  - Loot Fountain and banner on login.
- Death popup returns the player to town at full HP. F4 debug panel gains controls for flags, maps, boss tiers and items.
- Final doc sync: touchpoint paths and anything adjusted during testing.

---

## Verification (each phase)
1. Re-run the generators (`python tools/gen_zone1_content.py`, `gen_class_trees.py`, `gen_zone1_maps.py`) and confirm no stale `.tres` references remain (grep for deleted IDs).
2. Launch through the Godot MCP (`run_project` → `get_debug_output`): zero parse errors and zero `untyped_declaration` / `unsafe_*` warnings.
3. Save round-trip: play, save, reload, and diff the `save_data.json` keys against the `data_ids.md` §4 key map.
4. Use the F4 debug panel for each phase's acceptance criteria. Examples: sorting skips locked slots; Sylvanus T10 drops every unowned augment; a cost at 95% discount is still ≥ 1.
5. End-to-end slice playthrough: new account → Zone 0 → town → unlock all 3 stations → M4 gate → both branches → both mini-bosses → Sylvanus → `UNLOCK_ZONE_2`.
