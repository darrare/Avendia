> **Summary:** Defines Forgemaster Bram's Crafting Bench town station in Greenhollow Village (Zone 1), including active-only Equipment Forging with floor-ceiling clamping and Star (`★`) Forge Surge blooms, unique stat-family Monster Catalysts, timed Catalyst & Prismatic Gem Synthesis (`15-min` cap -> `∞` Apprentice Automation via `aug_z1_boss_sylvanus_2`), `Lv. 1–25+` Craftsmanship Mastery, and 7 piecewise Rank `1,000` station upgrade tracks.
> **Code Touchpoints:** `res://systems/crafting/crafting_rules.gd`, `res://data/defs/ItemDef.gd`, `res://ui/town/`, `res://autoloads/GameClock.gd`

# Crafting Bench (Forge)

*Separate town station from the **[Anvil](anvil.md)** (Masterworking, Gems, Salvage) and **[Brewing Cauldrons](cauldron.md)** (potions, reagents, transmutation). Shared systems — Augment Sigil Bar, Consolidated Ground Stacks, `60s` Catch-Up Banner, Star (`★`) standard, and Piecewise Rank `1–1,000` costs — live in [`cross_system_features.md`](cross_system_features.md). Crafted item quality never reads character `DROP_RARITY` or `LUCK`.*

## 1. Core Rules & Formulas

### A. Equipment Forging (`Tab 1: Forge Gear`)
* **Manual Action & Bag Space Gate:** Strictly manual (never automated, never auto-deposits into `AccountData.bank`). Crafting `N` items requires `free_item_bag_slots >= N` (`[Forge x5]`/`[x10]` disable if insufficient). Resolves immediately into `ItemBag`.
* **Starting Masterwork (`+0`):** All newly forged gear starts at **`mw_level = 0`**.
* **Base Roll Range & Floor-Ceiling Clamp:**
  * `current_ceiling = min(1.00, 0.75 + 0.00025 * bench_roll_ceiling)` (`0.75 -> 1.00` at Rank `1,000`).
  * `raw_floor = 0.25 + 0.00065 * bench_roll_floor` (`0.25 -> 0.90` at Rank `1,000`).
  * `effective_floor = min(current_ceiling, raw_floor)` *(UI shows cap warning if `raw_floor > ceiling`)*.
* **Forge Surge (`★` Max-Roll Affix Bloom):** Each rolled affix independently rolls `surge_chance = 0.0005 * bench_affix_surge` (`0% -> 50%` at Rank `1,000`). Triggered affixes snap to `1.00` with a **Gold/Amber Star (`★`)** ([`cross_system_features.md`](cross_system_features.md)).
  * *`x1` Craft:* Triggered affixes glow and bloom simultaneously (`~0.8s`, non-blocking, anvil chime).
  * *`x5`/`x10` Craft:* Compact **Forge Summary Strip** at bottom; `1+` Star items pulse Gold.
* **Monster Catalysts (`0–3` Slots — Affix & Rarity Targeting Only):**
  * `1` base -> `2` (`bench_catalyst_slots == 1`) -> `3` (`bench_catalyst_slots == 2`).
  * Catalysts **never alter roll floor or ceiling**. Each guarantees `1` chosen affix from its pool and adds **`+8%` Rarity Upgrade Chance**.
  * **Unique Stat-Family Lock:** Two Catalysts from the same stat family cannot be slotted together; random affixes exclude Catalyst-guaranteed families. Crafted gear never rolls drop-only **Legendary Efficiency Affixes**.

### B. Material, Catalyst & Prismatic Gem Synthesis (`Tab 2: Synthesis`)
* **Scope:** Tier I–V **Monster Catalysts** ([`catalysts.md`](catalysts.md)), Tier `3–4` **Radiant & Prismatic Gems** (from `mat_gem_fragment`), and non-smelted crafting components *(ore smelting is Zone 2+ Furnaces)*.
* **Speed & Material Multi-Craft:**
  * `final_time = base_time / (1.0 + 0.01 * bench_synth_speed + mastery_synth_speed_bonus)` (`11.0x` at Rank `1,000` before Mastery).
  * Multi-Craft yield scales `0% -> 250%` (`bench_mat_multicraft`, up to `3.5x` average output; **Tab 2 only**).
  * Canceling refunds `100%` of unconsumed ingredients for remaining queued items (active ticking item forfeit).
* **Pre-Augment Queue Cap (`15 Minutes` / `900s`):** `max_batch_qty = max(1, floor(900.0 / final_time))`, ticking in background while away.
* **Apprentice Automation (`∞` Endless Mode):** Unlocked permanently via **`aug_z1_boss_sylvanus_2`** (`boss_z1_core`, `1.0%` T1 base drop; `assigned_worker_id = "apprentice"` hook for future followers). Removes the `15-min` cap and runs online/offline until `MaterialStorage` runs out.
* **Output Bin & Routing:** Outputs accumulate in `output_bin` (never spawn ground loot while away). Opening after `>= 60s` shows the **Catch-Up Banner** ([`cross_system_features.md`](cross_system_features.md)) with **[Collect All]** routing stackables into `MaterialStorage` (and non-material overflow to consolidated `GroundLootItem` stacks). At **Craftsmanship Mastery Lv. 14**, completed `Tab 2` outputs auto-deposit straight into `MaterialStorage` / `AccountData.bank`.

### C. Craftsmanship Mastery (`Lv. 1–25+`, Independent Track)
XP formula: `100 * (level ^ 1.65)`. Earned via `Forge Gear` and `Synthesis` at the Crafting Bench only.

| Mastery Level | Account-Wide Unlock / Bonus |
| :--- | :--- |
| **Lv. 1** | Base Equipment Forging & Tier I Catalyst Synthesis. |
| **Lv. 2 / 11 / 19** | `+5%` / `+15%` / `+30%` cumulative `Tab 2` Material Synthesis Yield. |
| **Lv. 3 / 9 / 18** | **Min Rarity Floor I–III:** `Uncommon+` always (`Lv. 3`); `Rare+` with `1+` Catalyst (`Lv. 9`); `Epic+` with `2+` Catalysts (`Lv. 18`). |
| **Lv. 4 / 13 / 23** | `+5%` / `+10%` / `+15%` cumulative Account-Wide Gathering Speed. |
| **Lv. 5 / 8 / 17** | `+5%` / `+15%` / `+30%` cumulative `Tab 2` Synthesis Speed. |
| **Lv. 6 / 15 / 22** | `+5%` / `+10%` / `+15%` cumulative Innate Socket Chance on eligible slots. |
| **Lv. 7 / 16 / 24** | `+2%` / `+5%` / `+10%` cumulative Bonus Rarity Upgrade Chance on forged gear. |
| **Lv. 10 / 20 / 25+** | `+5%` / `+10%` / `+15%` cumulative **All Core Stats** account-wide. |
| **Lv. 12 / 21** | `-15%` / `-25%` cumulative Monster Catalyst Synthesis Cost. |
| **Lv. 14** | **Synthesis Auto-Deposit:** `Tab 2` stackables auto-route to `MaterialStorage` / `AccountData.bank`. |
| **Lv. 25+** | **Master Artisan:** `+1%` Craftsmanship EXP per level beyond `25`. |

### D. Crafting Bench Station Upgrades (`7` Tracks — Piecewise Rank `1–1,000`)
Uses the shared framework in [`cross_system_features.md`](cross_system_features.md).

| Track ID | Name | Z1 Material | Cap / Effect |
| :--- | :--- | :--- | :--- |
| `bench_roll_floor` | **Artisan Consistency** | `mat_copper_ore` | `0.25 -> 0.90` at Rank `1,000` (clamped to ceiling). |
| `bench_roll_ceiling` | **Masterwork Potential** | `mat_heartwood_shard` | `0.75 -> 1.00` at Rank `1,000`. |
| `bench_affix_surge` | **Forge Surge** | `mat_amber_honey` | `0% -> 50%` per-affix Star **`★`** (`1.00`) chance. |
| `bench_synth_speed` | **Artisan Velocity** | `mat_spore_cap` | Rank `1,000` (`11.0x`): `+1%` synthesis speed / rank. |
| `bench_mat_multicraft` | **Catalytic Synthesis** | `mat_slime_gel` | `0% -> 250%` Multi-Craft yield (**Tab 2 only**). |
| `bench_mat_discount` | **Material Efficiency** | `mat_orchard_log` | `95%` log discount on all Bench recipes (min `1`). |
| `bench_catalyst_slots` | **Catalyst Housing** | `mat_copper_ore` | Max Rank `2`: `1` (`R0`) -> `2` (`R1`) -> `3` (`R2`) Catalyst Slots. |

## 2. UI Layout & Interaction Flow
Opened via **Forgemaster Bram** (`UNLOCK_CRAFTING_BENCH` quest using starter `mat_copper_ore` + `mat_orchard_log`). `3`-Tab Graybox Panel:
* **Persistent Header:** **Catch-Up Banner** (`>= 60s` away), **Craftsmanship Mastery** bar + `[Milestones]`, and **Augment Sigil Bar** (`aug_z1_boss_sylvanus_2`).
* **Tab 1 — Forge Gear:** Craft-only & dual-source recipes, live `[effective_floor% – current_ceiling%]` preview, `1–3` unique-family Catalyst Slots, `[Forge x1/x5/x10]`, and Bottom **Forge Summary Strip**.
* **Tab 2 — Synthesis:** Monster Catalysts, Radiant/Prismatic Gems, & component batch input (`Max` = `15 min` pre-augment; `∞` Endless toggle with `aug_z1_boss_sylvanus_2`), progress bar, and **Output Bin** with `[Collect All]`.
* **Tab 3 — Station Upgrades:** Vertical list of the `7` upgrade tracks with `x1` / `x10` buy toggle.

## 3. Data & Save Persistence
* **`AccountData.crafting_bench` (`to_dict()` / `from_dict()`):** `unlocked: bool`, `craftsmanship_level: int`, `craftsmanship_exp: float`, `upgrades: Dictionary[StringName, int]` (`7` keys), `synthesis_queue` (`recipe_id`, `remaining_qty`, `endless`, `progress_sec`, `assigned_worker_id`), `output_bin: Dictionary[StringName, int]`, `last_tick_utc: int`, `last_checked_utc: int`, `catchup_summary`.
* **`ItemInstance`:** `mw_level = 0`, `forge_surge_affixes: Array[int]`.

## 4. Cross-System Hooks
* **`GroundLootItem.gd`:** Handles consolidated partial-pickup overflow on `output_bin` claim ([`cross_system_features.md`](cross_system_features.md)).
* **`GameClock.gd`:** Steps `synthesis_queue` offline, updating `output_bin` / `MaterialStorage` (`Lv. 14+`) and `catchup_summary`.
* **`AnvilStation.gd`:** Recognizes `★` max-rolled affixes and accepts forged `+0` gear into Masterworking ([`anvil.md`](anvil.md)).

## 5. Edge Cases & Acceptance Criteria
* `effective_floor` strictly clamps to `min(current_ceiling, raw_floor)`.
* Catalysts never alter base roll floor/ceiling and never duplicate stat families.
* `[Forge x1/x5/x10]` requires free `ItemBag` slots and never auto-deposits to `AccountData.bank`.
* `Tab 2` synthesis never spawns ground loot while away; `< 60s` visits silently clear `catchup_summary`.
* At `95%` max discount, all costs clamp to `>= 1` (never `0`).
