> **Summary:** Defines the account-wide Bestiary Monolith (per-mob kill tiers + Boss Tier `1–10` clear tracking) earning Monolith Points for cumulative account-wide passive buffs; read this when implementing kill milestones, boss tier scaling, or the Greenhollow Monolith UI.
> **Code Touchpoints:** `res://data/models/AccountData.gd`, `res://data/models/AccountSaveData.gd`, `res://entities/bosses/`, `res://systems/progression/`, `res://ui/town/`

# Bestiary Monolith & Boss Tiers

*Individual map progression kill gates (e.g., `25` kills on `M4` to enter `M5`/`M6`) remain **per-character**. **Bestiary Monolith** kill credits and Boss Tier clears are **account-wide** across all `8` roster slots.*

## 1. Core Rules & Formulas

### Account-Wide Mob Kill Tiers -> Monolith Points
* The **Greenhollow Bestiary Monolith** (giant graybox stone slab in `map_z1_town`; replicated in future hubs) tracks total **account-wide kills** for every enemy template (`EnemyDef`).
* Each enemy grants **`+1` Monolith Point** per crossed kill milestone (e.g., `100`, `500`, `1,000` kills — exact milestone thresholds live in `res://data/defs/`).
* Unlike map gates, every kill from any character on the roster adds to the same shared counter.

### Boss Tier Scaling (`Tier 1`–`Tier 10`, Exponential)
* After defeating a zone's core boss (e.g., **Sylvanus** in Zone 1) for the first time at **Tier 1**, players may re-summon the boss at progressively higher tiers up to **Tier 10**.
* **Exponential Scaling:** Tier `T` multiplies Boss HP and ATK by **`2^(T - 1)`**:
  * Tier 1 = `1x` (first clear) | Tier 2 = `2x` | Tier 3 = `4x` | Tier 4 = `8x` ... up to Tier 10 = `512x`.
* Higher Boss Tiers also raise `boss_rarity_bonus` and Zone Essence drops (see [`items_and_loot.md`](items_and_loot.md)).
* **First Clear Per Tier** awards **`+1` (or escalating) Monolith Points** account-wide, giving players a permanent long-term reason to push bosses across their roster.

### Monolith Point Reward Ladder
* Instead of separate micro-buffs per mob, **total Monolith Points** unlock cumulative **account-wide passive buffs** along a single milestone bar inside the Monolith UI (e.g., `+Gold Find %`, `+DROP_RATE %`, `+DROP_RARITY`, `+EXP Gain %`, `+Gather Speed/Yield %`, `+Core Stats`). Exact reward steps live canonically in `res://data/defs/`.

## 2. UI Layout & Interaction Flow
* Interacting with the **Bestiary Monolith** (`Interactable` + `InteractWalker`) in town opens a clean graybox panel with:
  * **Header Bar:** Total `monolith_points`, current active account-wide bonuses, and next point threshold.
  * **Monsters Tab:** Grid of zone mobs showing account-wide kill count, progress bar to next kill tier, and points earned.
  * **Boss Tiers Tab:** Shows each defeated boss's highest cleared tier (`0–10`), scaling multiplier (`2^(T-1)`), and points earned.

## 3. Data & Save Persistence
* **`AccountData` / `AccountSaveData` (`to_dict()` / `from_dict()`):**
  * `bestiary_kills: Dictionary[StringName, int]` (enemy ID -> total account-wide kills)
  * `boss_tiers_unlocked: Dictionary[StringName, int]` (boss ID -> highest unlocked tier, `1–10`; starts at `1`)
  * `boss_highest_tiers: Dictionary[StringName, int]` (boss ID -> highest cleared tier, `0–10`; starts at `0`)
  * `monolith_points: int` (derived or cached sum of earned mob + boss tier points)
* **Per-Character Contrast:** Map-gate kill counters remain inside `CharacterData` so every hero earns their own branch access.

## 4. Cross-System Hooks
* **Combat / Spawners:** Every enemy death increments **both** the active character's map-gate kill count and account-wide `bestiary_kills`.
* **Boss Arenas & Augments:** Boss victory updates `boss_highest_tiers[boss_id]` and `boss_tiers_unlocked[boss_id]` (`+1` up to `10`), scaling Greater Augment drop chances exponentially to `100%` at Tier `10` ([`cross_system_features.md`](cross_system_features.md)) and loot via [`items_and_loot.md`](items_and_loot.md).
* **Stats (`CombatCalculator.gd`):** Reads active Monolith Point bonus tier as an account-wide passive stat source.

## 5. Edge Cases & Acceptance Criteria
* Switching characters keeps `bestiary_kills`, `boss_highest_tiers`, and `monolith_points` identical across the roster.
* Map-gate kill requirements (`M4 -> M5/M6`) do **not** bypass per-character progression just because another hero unlocked them.
* Re-clearing a Boss Tier already completed grants loot normally without double-awarding Monolith Points.
* Boss Tier scaling applies `2^(T - 1)` cleanly without overflowing 32-bit integers on late-game bosses (use `int` / 64-bit GDScript integers).
