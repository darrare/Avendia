> **Summary:** Defines Apothecary Mira's Brewing Cauldrons & Alchemist Table in Greenhollow Village (Zone 1), including up to 10 physical town cauldrons, upfront finite batches vs. `∞` Craft Forever (`aug_z1_boss_sylvanus_3`) with iterative bottleneck wave math, unrestricted Rank I+II potion belt stacking, Mira's convenience vendor shop, `Lv. 1–25+` Alchemy Mastery, and 5 piecewise Rank `1,000` station upgrade tracks.
> **Code Touchpoints:** `res://systems/town_facilities/cauldron_rules.gd`, `res://data/defs/BrewRecipeDef.gd`, `res://data/defs/PotionDef.gd`, `res://autoloads/GameClock.gd`, `res://ui/town/`

# Brewing Cauldrons & Alchemist Table

*Separate town station from the **[Crafting Bench](crafting_bench.md)** and **[Anvil](anvil.md)**. Shared systems — Augment Sigil Bar, `60s` Catch-Up Banner, and Piecewise Rank `1–1,000` costs — live in [`cross_system_features.md`](cross_system_features.md). Canonical IDs live in [`../data_ids.md`](../data_ids.md).*

## 1. Core Rules & Formulas

### A. 10-Cauldron Array & Queue Mechanics
* Up to **`10` physical Cauldrons** stand side-by-side in Greenhollow Village (`Cauldron 1` unlocked via `UNLOCK_CAULDRON_TUTORIAL_DONE`; `2–10` via `cauldron_bay_unlock`). Active cauldrons tint liquid bubbles to `recipe.liquid_color`.
* **Finite Batch (`Craft N` — Base Mode):** Upfront deducts ingredients for `N` crafts into per-bay `escrowed_mats`, ticking continuously online/offline. Canceling refunds `100%` of unconsumed `escrowed_mats` (active ticking item forfeit).
* **`∞` Craft Forever (`aug_z1_boss_sylvanus_3` — `boss_z1_core`, `0.1%` T1):** Draws materials `1` craft at a time from `MaterialStorage` / `bank_gold` continuously.
  * **Multi-Cauldron Iterative Bottleneck Wave (Offline / Background, max `10` iterations):**
    1. For each active `∞` cauldron `i` using material `M`: `rate_i = discounted_cost_i / final_brew_time_i`.
    2. `t_min = min(remaining_elapsed_sec, min_M(available_stock_M / sum(rate_i)))`.
    3. Advance all active `∞` cauldrons by `t_min`, deduct mats, pause any starved cauldron, and repeat until `remaining_elapsed_sec == 0` or none remain active.
* **Array Presets & Low-Stock Pip:** `3` saved 10-slot presets (`4` at Alchemy Mastery `Lv. 8+`). A subtle HUD pip appears on the town Cauldron icon when any `∞` cauldron stalls out of materials.

### B. Brewing Formulas, Multi-Brew & Fixed-Ratio Transmutation
* **Brew Duration:** `final_brew_time = base_recipe_time / (1.0 + 0.01 * cauldron_brew_speed + mastery_brew_speed_bonus)` (`11.0x` at Rank `1,000` before Mastery).
* **Multi-Brew (`0%` to `500%`):** Every `100%` guarantees `+1` bonus output; remainder rolls for `+1` extra (`6x` output per `1x` input at `500%`).
* **Transmutation (`Fixed Ratio`):** Ignores `cauldron_mat_discount` (still benefits from Brew Speed & Multi-Brew) to prevent raw-to-rare inversion.
* **Output Routing:** Reagents/Zone Essences go straight to unlimited `MaterialStorage`. Potions go to `ItemBag` (or straight to **unlimited-stack `AccountData.bank`** at Alchemy Mastery `Lv. 6+`).

### C. Auto-Potion Belt Stacking & Mira's Vendor Shop
* **Unrestricted Stacking:** `2` free Auto-Potion Belt slots (`3rd` via Zone 1 Yellow quest `quest_z1_y2`) + `1` dedicated `HEAL` slot. **Same-family Rank I + Rank II potions stack freely** (e.g., `pot_might_1` + `pot_might_2`).
* **Bank-Linked Belt:** At **Alchemy Mastery Lv. 11**, all characters' Auto-Potion Belts automatically pull matching potions from `AccountData.bank` when `ItemBag` runs out (online & offline).
* **Apothecary Mira's Convenience Vendor:** `pot_heal_t1` (`50g`), `pot_heal_t2` (`250g`), `mat_sunpetal` (`15g`), `mat_dewcap_shroom` (`20g`) — emergency gold sink priced above manual farming efficiency.

### D. Zone 1 Complete Recipe Matrix *(Exact tuning lives in `res://data/defs/recipes/`)*
* **Reagents & MW Core:**
  * `rec_herbal_resin` (`mat_herbal_resin`): `3x mat_sunpetal` + `2x mat_slime_gel` (`6.0s`, Tutorial)
  * `rec_treated_plank` (`mat_treated_plank`): `3x mat_orchard_log` + `2x mat_heartwood_shard` (`6.0s`, Tutorial)
  * `rec_ess_z1_verdant` (`ess_z1_verdant`): `25x mat_dewcap_shroom` + `15x mat_amber_honey` (`15.0s`, Mastery `Lv. 2`)
* **Flat-HP Healing Draughts (`3.0s` CD):**
  * `rec_pot_heal_t1` (`pot_heal_t1`, `+60 HP`): `4x mat_sunpetal` + `5g` (`5.0s`, Tutorial)
  * `rec_pot_heal_t2` (`pot_heal_t2`, `+180 HP`): `6x mat_dewcap_shroom` + `1x mat_herbal_resin` + `25g` (`8.0s`, Mastery `Lv. 4`)
* **Buff Potions (`15 min` base duration):**
  * `rec_pot_might_1` (`+12 ATK`): `5x mat_sunpetal` + `3x mat_heartwood_shard` + `10g` (Tutorial)
  * `rec_pot_swift_1` (`+8% Haste`): `5x mat_sunpetal` + `3x mat_spore_cap` + `10g` (Tutorial)
  * `rec_pot_insight_1` (`+10% EXP`): `5x mat_dewcap_shroom` + `3x mat_pollen_dust` + `10g` (Mastery `Lv. 2`)
  * `rec_pot_forage_1` (`+12% Gather Speed`): `5x mat_orchard_log` + `3x mat_slime_gel` + `10g` (Mastery `Lv. 2`)
  * `rec_pot_luck_t1` (`+15 Luck`, retained utility brew): `5x mat_dewcap_shroom` + `3x mat_amber_honey` + `10g` (Mastery `Lv. 2`)
  * `rec_pot_might_2` (`+30 ATK`): `2x mat_sunpetal_nectar` + `2x mat_herbal_resin` + `40g` (Mastery `Lv. 5`)
  * `rec_pot_swift_2` (`+16% Haste`): `2x mat_sunpetal_nectar` + `4x mat_spore_cap` + `40g` (Mastery `Lv. 5`)
  * `rec_pot_insight_2` (`+20% EXP`): `2x mat_dewcap_spore` + `4x mat_pollen_dust` + `40g` (Mastery `Lv. 7`)
  * `rec_pot_forage_2` (`+25% Gather Speed`): `2x mat_amber_sap` + `2x mat_treated_plank` + `40g` (Mastery `Lv. 7`)
* **Upward Transmutations (`Fixed Ratio`, Mastery `Lv. 10`):**
  * `trans_sunpetal_nectar`: `50x mat_sunpetal` -> `1x mat_sunpetal_nectar` (`12.0s`)
  * `trans_amber_sap`: `50x mat_orchard_log` -> `1x mat_amber_sap` (`12.0s`)
  * `trans_dewcap_spore`: `50x mat_dewcap_shroom` -> `1x mat_dewcap_spore` (`12.0s`)
  * `trans_z1_verdant`: `60x mat_dewcap_shroom` -> `1x ess_z1_verdant` (`20.0s`)

### E. Alchemy Mastery (`Lv. 1–25+`, Independent Track)
XP formula: `100 * (level ^ 1.65)`. Earned exclusively via Cauldron brewing (`base_recipe_exp * (1.0 + 0.01 * cauldron_mastery_exp)`).

| Mastery Level | Account-Wide Unlock / Bonus |
| :--- | :--- |
| **Lv. 1** | Base brewing (`pot_heal_t1`, `pot_might_1`, `pot_swift_1`, basic reagents). |
| **Lv. 2** | Unlocks `ess_z1_verdant` mixed recipe, `pot_insight_1`, `pot_forage_1`, `pot_luck_t1`. |
| **Lv. 4** | Unlocks `pot_heal_t2` (`+180 HP`). |
| **Lv. 5** | Unlocks Rank II Combat Potions (`pot_might_2`, `pot_swift_2`). |
| **Lv. 6** | **Bank Auto-Deposit:** Brewed potions route straight into unlimited `AccountData.bank` stacks. |
| **Lv. 7** | Unlocks Rank II Utility Potions (`pot_insight_2`, `pot_forage_2`). |
| **Lv. 8** | `+15%` Account-Wide Brew Speed + `+1` Preset Slot (`3 -> 4`). |
| **Lv. 10** | Unlocks **Tab 2: Upward Material Transmutation** (`Fixed Ratio`). |
| **Lv. 11** | **Bank-Linked Potion Belt:** All characters auto-pull potions from `AccountData.bank`. |
| **Lv. 13** | `+10%` Account-Wide Potion Duration (`15m -> 16m 30s`). |
| **Lv. 15** | Unlocks Rank III Potions (requires Zone 2 arrival). |
| **Lv. 20** | `+15%` Account-Wide Potion Effect Potency. |
| **Lv. 25+** | Unlocks Rank IV Potions (Z3–Z4) + `+1%` Alchemy EXP per level beyond `25`. |

### F. Cauldron Station Upgrades (`5` Tracks — Piecewise Rank `1–1,000`)
Uses the shared framework in [`cross_system_features.md`](cross_system_features.md).

| Track ID | Name | Z1 Material | Cap / Effect |
| :--- | :--- | :--- | :--- |
| `cauldron_brew_speed` | **Alchemical Flame** | `mat_sunpetal` | Rank `1,000` (`11.0x`): `+1%` brew speed / rank. |
| `cauldron_multi_brew` | **Catalytic Yield** | `mat_slime_gel` | `0% -> 500%` Multi-Brew (`6x` output at Rank `1,000`). |
| `cauldron_mat_discount` | **Reagent Conservation** | `mat_dewcap_shroom` | `95%` log discount on standard brews (min `1`; ignored by transmutations). |
| `cauldron_mastery_exp` | **Arcane Distillation** | `mat_pollen_dust` | Rank `1,000` (`11.0x`): `+1%` Alchemy Mastery EXP / rank. |
| `cauldron_bay_unlock` | **Cauldron Array** | `mat_orchard_log` | Max Rank `9`: `1` (`R0`) -> **`10`** physical Cauldrons (`R9`). |

## 2. UI Layout & Interaction Flow
Click any town Cauldron or **Apothecary Mira's Alchemist Table** (`UNLOCK_CAULDRON_TUTORIAL_DONE` gather-first tutorial) for a `3`-Tab Graybox Panel:
* **Persistent Header:** **Catch-Up Banner** (`>= 60s` away), **Alchemy Mastery** bar + `[Milestones]`, and **Augment Sigil Bar** (`aug_z1_boss_sylvanus_3`).
* **Tab 1 — Brew & Array:** Left pane `1–10` Cauldron cards (liquid tint, progress, `∞` toggle, Cancel, Preset `1–3/4` bar); Right pane category filter, cost preview, batch input (`Max`, `∞`), `[Start Brewing]`.
* **Tab 2 — Transmute:** Unlocked at `Lv. 10`; shows `Fixed Ratio` upward conversions.
* **Tab 3 — Station Upgrades:** Vertical list of the `5` upgrade tracks with `x1` / `x10` buy toggle.

## 3. Data & Save Persistence
* **`AccountData.cauldron` (`to_dict()` / `from_dict()`):** `unlocked: bool`, `alchemy_level: int`, `alchemy_exp: float`, `upgrades: Dictionary[StringName, int]` (`5` keys), `bays` (`Array[Dictionary]`, `10` entries: `recipe_id`, `remaining_qty`, `escrowed_mats`, `endless`, `progress_sec`), `presets`, `last_tick_utc: int`, `last_checked_utc: int`, `catchup_summary`.
* **`CharacterData.potion_belt`:** `unlocked_slots: int` (`2 -> 3`), `slots` (`item_id`, `remaining_sec`), `heal_slot_id`, `heal_slot_count`, `auto_heal_threshold`.

## 4. Cross-System Hooks
* **`GameClock.gd`:** Steps finite bays via `escrowed_mats` and `∞` bays via Iterative Bottleneck Wave; pulls belt potions from `AccountData.bank` at `Lv. 11+`.
* **`CombatCalculator.gd` & Gathering:** Sums all active belt slots (allowing Rank I + II stacking) and multiplies potency by `1.15` at `Lv. 20+`.
* **`ApothecaryVendor.gd`:** Sells emergency heals & basic herbs at convenience prices above.

## 5. Edge Cases & Acceptance Criteria
* Standard brews clamp to `>= 1` at `95%` discount; Transmutations ignore `cauldron_mat_discount` completely.
* `AccountData.bank` unlimited stacks prevent Lv. 6 auto-deposit from filling all `96` slots.
* Slotting `pot_might_1` (`+12`) and `pot_might_2` (`+30`) together grants `+42 ATK` (`+48.3` at `Lv. 20+`).
* `< 60s` visits silently clear `catchup_summary`.
* Starting a brew with no bay selected assigns the lowest-indexed idle unlocked bay.
