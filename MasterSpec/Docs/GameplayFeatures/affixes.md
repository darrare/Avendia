> **Summary:** Defines `LINEAR` vs. `TEMPO` zone scaling, Bucket A/B/C standard affixes (`FIRST_STRIKE_DMG` replacing Execute), and the 8 drop-only Legendary Efficiency affixes (`ATK`-scaled); read this when modifying affix pools, rolling logic, or Legendary effects.
> **Code Touchpoints:** `res://data/defs/AffixDef.gd`, `res://data/defs/affixes/`, `res://systems/items/loot_roller.gd`, `res://autoloads/CombatCalculator.gd`

# Affixes & Legendary Efficiency Pool

*Item slots, rarity probabilities, paper-doll UI, and loot tables live in [`items_and_loot.md`](items_and_loot.md). Universal stat formulas live in [`../master_spec.md`](../master_spec.md).*

## 1. Core Rules & Formulas

### Affix Zone Scaling Modes (`AffixDef`)
* **`LINEAR`:** `1.0x` (Z1), `1.5x` (Z2), `2.2x` (Z3), `3.0x` (Z4).
* **`TEMPO`:** `1.0x` (Z1), `1.25x` (Z2), `1.5x` (Z3), `1.75x` (Z4) — protects multiplicative caps and `>100%` Mega-Crit pacing.

### Standard Stat Affix Pools *(All numeric roll ranges live canonically in `res://data/defs/affixes/`)*

| Bucket | Affix ID | Stat Key | Scaling | Eligible Slots |
| :--- | :--- | :--- | :--- | :--- |
| **A (Core)** | `affix_str` / `dex` / `int` / `wis` / `vit` | `STR`/`DEX`/`INT`/`WIS`/`VIT` | `LINEAR` | All `10` slots |
| **B (Combat)** | `affix_crit_chance` | `CRIT_CHANCE` | `TEMPO` | Main, Off, Gloves, Helm, Rings, Amulet |
| **B (Combat)** | `affix_crit_dmg` | `CRIT_DMG` | `LINEAR` | Main, Off, Gloves, Amulet |
| **B (Combat)** | `affix_haste` | `HASTE` *(Attack & Cast Speed)* | `TEMPO` | Helm, Gloves, Rings, Amulet, Off |
| **B (Combat)** | `affix_cdr` | `COOLDOWN_REDUCTION` *(distinct from `HASTE`)* | `TEMPO` | *(Gem-backed via Amethyst; optional affix pool)* |
| **B (Combat)** | `affix_boss_dmg` | `BOSS_DMG` | `LINEAR` | Main, Off, Rings, Amulet |
| **B (Combat)** | `affix_first_strike` | `FIRST_STRIKE_DMG` (`>80%` HP) | `LINEAR` | Main, Off, Gloves *(replaces Execute)* |
| **B (Combat)** | `affix_aoe_rad` | `AOE_RADIUS` | `TEMPO` | **Exclusive:** Gloves, Main, Off |
| **B (Combat)** | `affix_res_gen` | `RESOURCE_GEN` | `TEMPO` | Helm, Chest, Off, Rings, Amulet |
| **B (Combat)** | `affix_dmg_red` | `DAMAGE_REDUCTION` | `TEMPO` | Chest, Pants, Helm, Off |
| **B (Combat)** | `affix_loh` | `LIFE_ON_HIT` | `LINEAR` | Main, Gloves, Rings |
| **C (Utility)** | `affix_luck` | `LUCK` | `LINEAR` | Helm, Amulet, Rings, Off |
| **C (Utility)** | `affix_drop_rarity` | `DROP_RARITY` | `TEMPO` | Helm, Amulet, Rings, Off |
| **C (Utility)** | `affix_exp` | `EXP_GAIN` | `TEMPO` | Helm, Amulet, Rings |
| **C (Utility)** | `affix_gold` | `GOLD_FIND` | `LINEAR` | Chest, Pants, Boots, Rings |
| **C (Utility)** | `affix_move_spd` | `MOVE_SPEED` | `TEMPO` | **Exclusive:** Boots |
| **C (Utility)** | `affix_jump_hgt` | `JUMP_HEIGHT` | `TEMPO` | **Exclusive:** Boots |

*(`EXECUTE_DMG` is removed from gear affixes in favor of `FIRST_STRIKE_DMG`, enabling satisfying 1-shot thresholds on healthy enemies. Offline efficiency is locked to `10%` base rate; see [`roster_and_idle.md`](roster_and_idle.md).)*

### Drop-Only Legendary Efficiency Affixes (`8` Active — Max `1` per unique ID equipped)
*Every damaging Legendary effect scales off **`ATK`**, never directly off raw attributes.*
1. `leg_univ_overcrit` (**Precision Overflow**): Mega-Crits restore `6` primary resource (`1.0s` ICD).
2. `leg_univ_mobility` (**Fleetfoot Rhythm**): Mobility skill reduces other active skill cooldowns by `1.2s`.
3. `leg_univ_first_strike` (**Opening Momentum**): Hits against enemies above `80%` HP grant `+20%` Move Speed & `+15%` Attack/Cast Speed for `3.0s` (`3.0s` ICD).
4. `leg_univ_boss_opener` (**Vanguard's Opening**): First skill hit vs. Boss/Elite deals `+45%` damage and applies `10%` vulnerability (`5.0s`).
5. `leg_univ_sustain` (**Aegis Conversion**): `15%` of Life on Hit overheal becomes a shield up to `20%` Max HP.
6. `leg_univ_gather` (**Prospector's Instinct**): In Gather Mode, every 5th tick triggers double yield (`+100%`).
7. `leg_war_rage_dump` (**Seismic Overdrive** — *Warrior*): Spending `50+` Rage in `3.0s` triggers a `180x90 px` shockwave for **`120%` ATK Physical**.
8. `leg_mag_mana_window` (**Arcane Equilibrium** — *Mage*): Casting above `75%` Mana deals `+30%` damage; below `25%` refunds `35%` cost.

## 2. UI Layout & Interaction Flow
* Standard affixes display on item tooltips with rolled value and scaling tier; Masterworked milestone spikes (`+5/+10/+15/+20`) render with a highlighted star/badge.
* Legendary Efficiency Affixes display in a dedicated orange block at the bottom of the tooltip; duplicate equipped IDs show an `[Inactive — Duplicate]` note.

## 3. Data & Save Persistence
* **Templates (`.tres`, read-only):** `AffixDef.gd` (`scaling_mode`, `required_archetype`, `params`, `get_zone_multiplier()`, `allows_slot()`). Individual T1 min/max ranges live inside `res://data/defs/affixes/`.
* **Runtime Storage:** Stored as rolled entries inside `ItemInstance` (`to_dict()` / `from_dict()`).

## 4. Cross-System Hooks
* **`CombatCalculator.gd`:** Evaluates standard affixes, Masterwork milestone boosts, and unique active Legendary Efficiency effects.
* **Monster Catalysts:** Guaranteed crafting affixes pull exclusively from eligible standard affix pools ([`catalysts.md`](catalysts.md)).

## 5. Edge Cases & Acceptance Criteria
* Duplicate unique Legendary Efficiency IDs across equipped slots never stack (only `1` active).
* Exclusive affixes (`MOVE_SPEED`, `JUMP_HEIGHT`, `AOE_RADIUS`) never roll on ineligible slots.
* Crafted items never roll Legendary Efficiency Affixes.
* No affix or Legendary effect references `EXECUTE_DMG` or raw attribute % damage scaling.
