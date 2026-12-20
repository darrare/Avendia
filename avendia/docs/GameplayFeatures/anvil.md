> **Summary:** Defines Tinker Vesper's Anvil town station in Greenhollow Village (Zone 1), including deterministic `+1–+20` Masterworking with `+15%–+25%` variable affix milestones, Star (`★`) max-roll highlights, Keep Current vs. Take New milestone rerolls, 2-socket combat-style Gem Socketing, Zone-based Salvage & Field Auto-Salvage, `Lv. 1–25+` Anvil Mastery, and 6 piecewise Rank `1,000` station upgrade tracks.
> **Code Touchpoints:** `res://systems/crafting/masterwork_rules.gd`, `res://systems/crafting/salvage_rules.gd`, `res://autoloads/CombatCalculator.gd`, `res://data/models/ItemInstance.gd`, `res://ui/town/`

# Anvil (Masterworking, Gems, Salvage & Upgrades)

*Separate town station from the **[Crafting Bench](crafting_bench.md)** (creating gear & Catalysts) and **[Brewing Cauldrons](cauldron.md)** (potions & transmutation). Shared systems — Augment Sigil Bar, Field Auto-Salvage filter, Star (`★`) standard, and Piecewise Rank `1–1,000` costs — live in [`cross_system_features.md`](cross_system_features.md). Canonical IDs live in [`../data_ids.md`](../data_ids.md).*

## 1. Core Rules & Formulas

### A. Masterworking (`+1` to `+20`)
* **Eligibility & Success Rate:** Any equipment piece (crafted or dropped) from any `zone_tier`, **`100%` deterministic success** (zero failure/reset risk).
* **Base Stat Scaling:** `+3%` per level (`+60%` at `+20`): `final_base_stat = round(rolled_base_stat * (1.0 + 0.03 * mw_level))`.
* **Standard Cost Curve (`+1–4`, `+6–9`, `+11–14`, `+16–19`):**
  * **Band Materials:** Band 1 (`+1–5`) Zone 1 mats (`mat_copper_ore`, `mat_orchard_log`, `mat_dewcap_shroom`), Band 2 (`+6–10`) Zone 2, Band 3 (`+11–15`) Zone 3, Band 4 (`+16–20`) Zone 4.
  * **Step Multiplier:** `2 ^ ((target_mw_level - 1) % 5)` (`1x, 2x, 4x, 8x`), scaling exponentially with `item_level` and discounted by `anvil_mw_discount` + Anvil Mastery.
* **Variable Milestones (`+5, +10, +15, +20`):**
  * **Cost:** `1x` matching Zone Essence (`ess_z1_verdant`, `ess_z2_molten`, `ess_z3_sky`, `ess_z4_astral`) + `16x` band reagents + gold.
  * **Mechanic:** Randomly selects `1` existing affix and rolls an integer percentage in **`[min_roll, 25%]`** (base `15%–25%`, raised to `20%–25%` via *Masterwork Momentum* milestones), additive to `affix_milestone_bonus[i]`: `final_affix_value = rolled_affix_value * (1.0 + affix_milestone_bonus[i])`.
  * **Max-Roll Highlight:** `+25%` (`0.25`) displays with a **Gold/Amber Star (`★`)** and Gold/Amber text (see [`cross_system_features.md`](cross_system_features.md)).
* **Milestone Reroll ("Keep Current vs. Take New"):**
  * Opens on hitting `+5/+10/+15/+20` (reopenable later). Costs `1x` matching Zone Essence + escalating Gold (`base_reroll_gold * min(128, 2 ^ mw_rerolls_used)`), discounted by `anvil_reroll_discount` + Anvil Mastery.
  * Guarantees selecting a *different* affix on items with `2+` affixes. Displays **Current Roll** vs. **New Roll** side-by-side; never downgrades unless player clicks **Take New**.

### B. Gem Socketing (Combat-Style Gems)
* **Eligible Slots & Cap:** **Weapons, Chestpieces, Amulets, and Rings** only — **`2` max sockets per item** (`8` total across a loadout).
* **5 Families × 4 Tiers (`20` IDs in [`../data_ids.md`](../data_ids.md)):**
  * **Ruby (`gem_ruby_t1..t4`):** `+Crit Chance %`
  * **Topaz (`gem_topaz_t1..t4`):** `+Crit Damage %`
  * **Emerald (`gem_emerald_t1..t4`):** `+Haste %` *(Attack & Cast Speed)*
  * **Sapphire (`gem_sapphire_t1..t4`):** `+First Strike DMG %` (`>80%` HP)
  * **Amethyst (`gem_amethyst_t1..t4`):** `+COOLDOWN_REDUCTION %` *(distinct stat from Attack/Cast Speed `HASTE`)*
* **Acquisition & Salvage:** Tiers `1–2` drop directly from Mining nodes (`M6` Copper Vein + Z2–Z3 veins). Tiers `3–4` craft on [Crafting Bench](crafting_bench.md) `Tab 2` from **`mat_gem_fragment`**. Salvaging any gem at the Anvil returns `mat_gem_fragment` straight to `MaterialStorage`.
* **Sockets & Free Swapping:** Rare innate chance (`1` or very rarely `2`) on drop/craft; additional sockets punched at the Anvil via `anvil_socket_punch` (cost scales with `item_level`, discounted by `anvil_socket_discount` + Mastery). Socketing/unsocketing is **`0g`** and routes directly to unlimited `MaterialStorage`.

### C. Salvage & Field Auto-Salvage
* **Zero Investment Refund:** Crafted mats, Catalysts, MW levels, and spent Zone Essences are **never refunded** (`+20` salvages identically to `+0`).
* **Zone-Based Scrap:** `final_scrap_qty = floor(zone_base_scrap[zone_tier][rarity] * (1.0 + 0.01 * anvil_salvage_yield + mastery_scrap_bonus))` — strictly lower than crafting cost (zero profit loops; the code clamps a craftable item's scrap below its total craft cost). *Implementation numbers (`salvage_rules.gd`, ASSUMPTION): Zone 1 base scrap Common/Uncommon/Rare/Epic/Legendary = `1/2/4/7/12`, ×3 per later zone; Zone Scrap is paid as the zone band log (`mat_orchard_log` in Zone 1).*
* **Essence Extraction:** Dropped Legendaries guarantee `1x` matching Zone Essence (plus bonus chance via `anvil_essence_extract` + Mastery). Rare/Epic salvage rolls against `anvil_essence_extract` + Mastery for Essence Shards/Cores.
* **Field Auto-Salvage:** Uses `AccountData.loot_filter_max_rarity` ([`cross_system_features.md`](cross_system_features.md)): **Anvil Mastery Lv. 5** auto-salvages filtered `Common` drops; **`aug_z1_boss_sylvanus_1`** (`boss_z1_core`, `10%` T1) upgrades Field Auto-Salvage to *all* filtered rarities (`Common`–`Rare`) both online and offline.
* **Hard Lock Protection:** Locked slots (`ItemBag`/`AccountData.bank`) and equipped items are strictly immune to Salvage Hammer and Bulk Salvage.

### D. Anvil Mastery (`Lv. 1–25+`, Independent Track)
XP formula: `100 * (level ^ 1.65)`. Earned via Masterworking, Milestone Rerolls, Socket Punching, Salvaging, and Field Auto-Salvage.

| Mastery Level | Account-Wide Unlock / Bonus |
| :--- | :--- |
| **Lv. 1** | Unlocks Masterworking (`+1–+20`), Gem Socketing, and Salvage Hammer. |
| **Lv. 2 / 8 / 16** | `+5%` / `+15%` / `+30%` cumulative Zone Scrap Salvage Yield. |
| **Lv. 3 / 17** | `-5%` / `-15%` cumulative Masterworking Gold & Material Cost. |
| **Lv. 4 / 13 / 23** | `+5%` / `+10%` / `+15%` cumulative Account-Wide Armor & Max HP. |
| **Lv. 5** | **Apprentice Auto-Salvage (`Common`):** Ground-filtered `Common` drops auto-salvage into `MaterialStorage` + Anvil Mastery EXP. |
| **Lv. 6 / 12 / 19** | `+5%` / `+15%` / `+30%` cumulative Essence Extraction Chance. |
| **Lv. 7** | `-5%` Milestone Reroll Cost (gold & Zone Essences). |
| **Lv. 9 / 14 / 18 / 22 / 25** | **Masterwork Momentum I–V:** Raises min Milestone roll floor `15% -> 16% -> 17% -> 18% -> 19% -> 20%` (`[20%–25%]`). |
| **Lv. 10 / 20** | `+5%` / `+10%` cumulative Account-Wide Base Weapon ATK. |
| **Lv. 11 / 21** | `-10%` / `-25%` cumulative Socket Punching Cost. |
| **Lv. 15 / 24** | **Gem Resonance I–II:** Socketed Gems grant `+10%` / `+20%` increased stats account-wide. |
| **Lv. 25+** | **Grandmaster Smith:** `+1%` Anvil Mastery EXP per level beyond `25`. |

### E. Anvil Station Upgrades (`6` Tracks — Piecewise Rank `1–1,000`)
Uses the shared framework in [`cross_system_features.md`](cross_system_features.md).

| Track ID | Name | Z1 Material | Cap / Effect |
| :--- | :--- | :--- | :--- |
| `anvil_salvage_yield` | **Scrap Mastery** | `mat_orchard_log` | Rank `1,000` (`11.0x`): `+1%` salvage yield / rank. |
| `anvil_mw_discount` | **Masterwork Efficiency** | `mat_copper_ore` | `95%` log discount on MW gold & reagents (min `1`). |
| `anvil_reroll_discount` | **Reforging Precision** | `mat_heartwood_shard` | `95%` log discount on Milestone Reroll gold & essences (min `1`). |
| `anvil_socket_discount` | **Socket Artistry** | `mat_gem_fragment` | `95%` log discount on Socket Punching gold & mats (min `1`). |
| `anvil_essence_extract` | **Essence Extraction** | `mat_dewcap_shroom` | Rank `1,000` log scaling: Rare/Epic shard chance & bonus Legendary Essences. |
| `anvil_socket_punch` | **Socket Capacity** | `mat_copper_ore` | Max Rank `2`: unlocks punching up to `1` (`R1`) / `2` (`R2`) sockets. |

## 2. UI Layout & Interaction Flow
Opened via **Tinker Vesper** (`UNLOCK_ANVIL` repair quest using starter `mat_copper_ore` + `mat_orchard_log`). `3`-Tab Graybox Panel beside the character's `48`-slot `ItemBag`:
* **Persistent Header:** **Anvil Mastery** level/EXP bar, `[Milestones]` button, and **Augment Sigil Bar** (`aug_z1_boss_sylvanus_1`).
* **Tab 1 — Modify:** Central drag-and-drop Target Slot; Left pane **Masterworking** (`MW +X/+20`, base preview, `★` affixes, Milestone Reroll modal); Right pane **Gem Sockets** (up to `2`, **Punch Socket**, `MaterialStorage` gem picker, `0g` unsocket).
* **Tab 2 — Salvage:** Toggleable **Salvage Hammer** cursor (hover previews yield; `ESC`/right-click exits), **Bulk Rarity Salvage** buttons (`Common`, `Uncommon`, `Rare` confirm; Legendaries require single click), and synced **Loot Filter** dropdown.
* **Tab 3 — Station Upgrades:** Vertical list of the `6` upgrade tracks with `x1` / `x10` buy toggle.

## 3. Data & Save Persistence
* **`AccountData.anvil` (`to_dict()` / `from_dict()`):** `unlocked: bool`, `anvil_level: int`, `anvil_exp: float`, `upgrades: Dictionary[StringName, int]` (`6` track keys above). Also reads global `unlocked_augments` and `loot_filter_max_rarity` ([`cross_system_features.md`](cross_system_features.md)).
* **`ItemInstance`:** `mw_level: int` (`0..20`), `mw_rerolls_used: int`, `affix_milestone_bonus: Array[float]`, `socket_count: int` (`0..2`), `socketed_gems: Array[StringName]`.

## 4. Cross-System Hooks
* **`CombatCalculator.gd`:** Applies `1.0 + 0.03 * mw_level`, `1.0 + affix_milestone_bonus[i]`, socketed gem stats, and `Gem Resonance` (`+10%` / `+20%`).
* **`loot_generator.gd` & `GameClock.gd`:** Runs Field Auto-Salvage online and during offline login loot rolls ([`cross_system_features.md`](cross_system_features.md)).
* **`CraftingBench.gd`:** All forged gear starts at `mw_level = 0` ([`crafting_bench.md`](crafting_bench.md)).

## 5. Edge Cases & Acceptance Criteria
* Salvaging any crafted item yields strictly fewer materials than its crafting cost even at `anvil_salvage_yield = 1000`.
* Locked slots and equipped items are strictly immune to Hammer and Bulk Salvage.
* Unsocketing works smoothly with a `48/48` full `ItemBag` (gems route directly to `MaterialStorage`).
* Closing the Milestone Reroll modal without clicking **Take New** preserves **Current Roll**.
* `socket_count` never exceeds `2` and refuses ineligible slots (`Helmet`, `Gloves`, `Pants`, `Boots`, `Offhand`).
* At `95%` max discount, all costs clamp to `>= 1` (never `0`).
