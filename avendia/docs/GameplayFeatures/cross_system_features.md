> **Summary:** Defines shared cross-station systems and standards across Avendia: Greater & Lesser Boss Augments, the Ground Loot Filter & Field Auto-Salvage pipeline, Consolidated Ground Stacks with Partial Pickup, `60s` Station Catch-Up Banners, Diablo 4-style Gold/Amber Star (`★`) max-roll indicators, and the Piecewise Rank `1–1,000` Station Upgrade Cost framework; read this whenever implementing systems shared across the Anvil, Crafting Bench, Cauldrons, or loot pipeline.
> **Code Touchpoints:** `res://systems/items/boss_augment_rules.gd`, `res://systems/items/loot_generator.gd`, `res://entities/drops/ground_drop.gd`, `res://systems/town_facilities/station_upgrade_rules.gd`, `res://autoloads/AccountManager.gd`, `res://autoloads/GameClock.gd`

# Cross-System Features & Shared Rules

*Consolidates rules shared by multiple town stations, loot tables, and storage containers (`SAVE_VERSION = 4`). Exact numerical curves live canonically inside `res://data/defs/`.*

## 1. Core Rules & Formulas

### A. Greater & Lesser Boss Augments (Account-Wide Unlocks)
* **Account-Wide Uniqueness:** Augments are permanent unlocks stored in `AccountData.unlocked_augments` (`Array[StringName]`). Once unlocked, an augment has `0%` drop weight and can never drop again.
* **Sequential Boss Tiers (`Tier 1 -> Tier 10`):** Each Zone End-Boss tracks `boss_tiers_unlocked` (starting at `1`; clearing `Tier N` unlocks `Tier N + 1`) and `boss_highest_tiers` (starting at `0`; see [`bestiary_monolith.md`](bestiary_monolith.md)).
* **Greater Augments (Zone End-Bosses — `3` per Boss, Independent Rolls):**
  * Each unowned Greater Augment rolls **independently** on boss defeat (multiple can drop in one kill).
  * Base Tier 1 rates: **#1 = `10.0%` (`0.10`)**, **#2 = `1.0%` (`0.01`)**, **#3 = `0.1%` (`0.001`)**.
  * Exponential Tier scaling (`boss_tier` in `1..10`):
    $$\text{effective\_chance} = \min\Big(1.0,\; \text{base\_rate} \times \left(\frac{1.0}{\text{base\_rate}}\right)^{\frac{\text{boss\_tier} - 1}{9.0}} \times \text{drop\_rate\_multiplier}\Big)$$
  * At **Tier `10`**, every unowned Greater Augment is guaranteed **`100%`**.
* **Zone 1 End-Boss Greater Augments (`boss_z1_core` — Sylvanus):**
  1. `aug_z1_boss_sylvanus_1` (Base `10.0%` — **[Anvil](anvil.md)**): Upgrades Field Auto-Salvage so *all* ground-filtered rarities (`Common`–`Rare`) auto-salvage into `MaterialStorage` + Anvil Mastery EXP.
  2. `aug_z1_boss_sylvanus_2` (Base `1.0%` — **[Crafting Bench](crafting_bench.md)**): Unlocks **Apprentice Automation** (removes `15-min` queue cap and enables `∞` Endless Synthesis).
  3. `aug_z1_boss_sylvanus_3` (Base `0.1%` — **[Brewing Cauldrons](cauldron.md)**): Unlocks **`∞` Craft Forever** mode on all Cauldrons.
* **Lesser Augments (Mini-Bosses — `1` per Mini-Boss, Single Tier):**
  * Each Mini-Boss drops `1` Lesser Augment at **`10.0%` base chance** (`min(1.0, 0.10 * drop_rate_multiplier)`). Specific Zone 1 mini-boss Lesser Augments will be defined in a future pass.

### B. Ground Loot Filter & Field Auto-Salvage Pipeline
* Account-wide rarity filter: `AccountData.loot_filter_max_rarity` (`-1 = Off`, `0 = Common`, `1 = Uncommon`, `2 = Rare`).
* On monster drop (active combat & offline `GameClock` rolls):
  1. If `item.rarity <= loot_filter_max_rarity` and Auto-Salvage applies (`Common` at Anvil Mastery `Lv. 5+`, or `Common`–`Rare` with `aug_z1_boss_sylvanus_1`), the item skips the ground/`ItemBag`, converts straight to Zone Scrap in `MaterialStorage`, and grants **Anvil Mastery EXP** ([`anvil.md`](anvil.md)).
  2. Otherwise, if filtered without Auto-Salvage, it is silently destroyed without spawning on the ground.

### C. Consolidated Ground Stacks & Partial Stack Pickup
* When claiming a station `output_bin` overflows `ItemBag` for non-material items, excess quantities spawn beside the station as **`1` consolidated `ground_drop.gd` stack per `item_id`** carrying its remaining `qty`.
* Walking over a stack transfers `taken = min(ground_qty, available_bag_capacity)` and decrements `ground_qty -= taken` in place until `ground_qty == 0`.

### D. Piecewise Rank `1–1,000` Station Upgrade Framework (`station_upgrade_rules.gd`)
Shared deterministic cost engine for **Anvil**, **Crafting Bench**, and **Brewing Cauldrons** tracks:
* **Hard Cap (`Rank 1,000`):** Zones 1–4 cap at `1,000` (`250` ranks per zone band: `1–250` Z1, `251–500` Z2, `501–750` Z3, `751–1,000` Z4).
* **Piecewise Cost (Resets Base Each Zone Band):**
  * `band_rank = (target_rank - 1) % 250`
  * `material_cost = floor(band_base_mat * (1.022 ^ band_rank))`
  * `gold_cost = floor(band_base_gold * (1.025 ^ band_rank))`
* **95% Logarithmic Discount Floor:** Cost-reduction tracks scale via `min(0.95, 0.95 * (ln(1 + rank) / ln(1 + 1000)))` and clamp final costs to `max(1, ceil(base_cost * (1.0 - discount)))` — never `0`.

## 2. UI Layout & Interaction Flow
* **In-Station Augment Sigil Bar:** Every station header ([Anvil](anvil.md), [Crafting Bench](crafting_bench.md), [Brewing Cauldrons](cauldron.md)) renders icons for all augments affecting that station. Unlocked sigils glow Gold/Cyan; locked sigils are greyed out with a lock icon. Hovering/clicking shows effect + source boss/zone.
* **`60-Second` Station Catch-Up Banner:** Background-ticking stations (Cauldrons, Crafting Bench) show a dismissible away summary when `current_utc - last_checked_utc >= 60`, then reset `catchup_summary`. Opening within `< 60s` clears silently.
* **Diablo 4-Style Gold/Amber Star (`★`) Max-Roll Standard:** Max-rolled affixes — both **Anvil Masterwork Milestones (`+25%`)** and **Crafting Bench Forge Surge (`1.00`)** — render a **Gold/Amber Star icon (`★`)** with highlighted **Gold/Amber text** (never `"MAX"`).

## 3. Data & Save Persistence
* **`AccountData` / `AccountSaveData` (`to_dict()` / `from_dict()`):**
  * `unlocked_augments: Array[StringName]`
  * `boss_tiers_unlocked: Dictionary[StringName, int]` (default `1` per zone boss, `1..10`)
  * `loot_filter_max_rarity: int` (`-1` Off, `0` Common, `1` Uncommon, `2` Rare)
* Station-specific upgrade dictionaries and `last_checked_utc` / `catchup_summary` live in [`anvil.md`](anvil.md), [`crafting_bench.md`](crafting_bench.md), and [`cauldron.md`](cauldron.md).

## 4. Cross-System Hooks
* **`BestiaryMonolith`:** Shares `boss_tiers_unlocked` / `boss_highest_tiers` for Tier `1–10` boss progression ([`bestiary_monolith.md`](bestiary_monolith.md)).
* **`GameClock.gd`:** Runs Field Auto-Salvage during offline login loot rolls and accumulates `catchup_summary` for ticking stations ([`roster_and_idle.md`](roster_and_idle.md)).
* **`AccountData.bank`:** Unlimited stack size supports station auto-deposit without flooding `96` bank slots ([`bank_and_potions.md`](bank_and_potions.md)).

## 5. Edge Cases & Acceptance Criteria
* Owned augments never drop a second time (`0%` drop weight).
* At Boss Tier `10`, every unowned Greater Augment rolls at `100%` chance.
* All `95%`-discounted station costs clamp to `>= 1` (never `0`).
* Partial pickup never deletes excess items when `ItemBag` hits capacity.
* Opening a station UI within `< 60s` suppresses the catch-up banner and clears pending summary counters silently.
