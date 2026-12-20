> **Summary:** Defines the 5-tier Monster Catalyst synthesis ladder (`10 -> 100,000` raw drops), Zone 1 catalyst stat families, unique-family slotting, and `+8%` rarity upgrade bonuses used on the Crafting Bench; read this when implementing or tuning catalysts.
> **Code Touchpoints:** `res://systems/crafting/crafting_rules.gd`, `res://data/defs/MaterialDef.gd`, `res://data/defs/materials/`

# Monster Catalysts

*Note: **Monster Catalysts (`cat_mon_z*`)** are stackable crafting augments synthesized on **[Crafting Bench](crafting_bench.md) `Tab 2`** and slotted on `Tab 1: Forge Gear`. They are completely separate from **Zone Essences / MW Cores** (`ess_z1_verdant`, etc.) used for Masterworking at the **[Anvil](anvil.md)**. See [`../data_ids.md`](../data_ids.md) for canonical IDs.*

## 1. Core Rules & Formulas

### 5-Tier Monster Catalyst Synthesis (`10x` Exponential Scaling)
Synthesized on **Crafting Bench `Tab 2: Synthesis`** (timed queue, `15-min` pre-augment cap -> `∞` Apprentice Automation via `aug_z1_boss_sylvanus_2`; see [`crafting_bench.md`](crafting_bench.md)).

* **Strict Roll Isolation:** Slotting Monster Catalysts **never modifies** an item's base roll floor or ceiling (`[effective_floor, current_ceiling]` is controlled strictly by Crafting Bench upgrades).
* **Affix Guarantee & Rarity Bonus:** Each slotted Catalyst guarantees **`1` chosen affix** from its stat family (higher tiers raise that affix's roll floor) and adds **`+8%` Rarity Upgrade Chance**.

| Catalyst Tier | Base Raw Drop Cost | Guaranteed Affix Floor | `catalyst_power_mult` | Slot Rarity Bonus |
| :--- | :--- | :--- | :--- | :--- |
| **Tier I (Minor)** | `10` | `0%–100%` | `1.0x` | `+8%` |
| **Tier II (Refined)** | `100` | `40%–100%` | `1.25x` | `+8%` |
| **Tier III (Greater)** | `1,000` | `65%–100%` | `1.6x` | `+8%` |
| **Tier IV (Grand)** | `10,000` | `85%–100%` | `2.1x` | `+8%` |
| **Tier V (Ascendant)** | `100,000` | `95%–100%` | `3.0x` | `+8%` |

* **Unique Stat-Family Lock:** Up to **`3` Catalyst Slots** unlock via `bench_catalyst_slots` (`1` base -> `2` -> `3`). Two Catalysts targeting the **same stat family** cannot be slotted simultaneously, and remaining random affixes exclude all Catalyst-guaranteed stat families.
* **Cost Discounts:** Raw drop synthesis costs scale down with Craftsmanship Mastery (`-15%` at `Lv. 12`, `-25%` at `Lv. 21`) and `bench_mat_discount` (clamped to `>= 1`).
* **Zone 1 Families (`cat_mon_z1_<family>_t1..t5` — one ID per tier; the family names below are the `<family>` prefix):**
  * `cat_mon_z1_gel` (from `mat_slime_gel`): `VIT` / `DAMAGE_REDUCTION` / `LIFE_ON_HIT`
  * `cat_mon_z1_spore` (from `mat_spore_cap`): `WIS` / `RESOURCE_GEN` / `HASTE`
  * `cat_mon_z1_wood` (from `mat_heartwood_shard`): `STR` / `BOSS_DMG` / `FIRST_STRIKE_DMG`
  * `cat_mon_z1_pollen` (from `mat_pollen_dust`): `INT` / `AOE_RADIUS` / `EXP_GAIN`
  * `cat_mon_z1_amber` (from `mat_amber_honey`): `DEX` / `CRIT_CHANCE` / `CRIT_DMG`

*(Monster sources live in [`../Zones/zone_1.md`](../Zones/zone_1.md).)*

## 2. UI Layout & Interaction Flow
* Synthesized on **Crafting Bench `Tab 2: Synthesis`** directly into unlimited `MaterialStorage` (via `output_bin` or auto-deposit at Craftsmanship Mastery `Lv. 14+`).
* On **`Tab 1: Forge Gear`**, each unlocked Catalyst Slot accepts `1` Catalyst and greys out matching stat families once selected.

## 3. Data & Save Persistence
* **Templates (`.tres`, read-only):** `MaterialDef.gd` (`catalyst_tier: int`, `stat_family: StringName`, `target_affix_ids: Array[StringName]`).
* **Runtime Storage:** Stored exclusively in account-wide `MaterialStorage` under Category `10` (**Monster Catalysts**; [`../data_ids.md`](../data_ids.md)).

## 4. Cross-System Hooks
* **Crafting Bench:** Reads `catalyst_power_mult` and `+8%` Rarity Upgrade Chance during `Tab 1` forging ([`crafting_bench.md`](crafting_bench.md)).
* **Affixes:** Guaranteed affixes pull from eligible standard affix pools ([`affixes.md`](affixes.md)).
* **Salvage:** Catalysts spent during crafting or synthesis are **never refunded** on salvage ([`anvil.md`](anvil.md)).

## 5. Edge Cases & Acceptance Criteria
* Catalyst tier availability is gated solely by raw materials owned.
* Slotting Catalysts never modifies `effective_floor` or `current_ceiling`.
* Two Catalysts from the same `stat_family` cannot be slotted together.
* Synthesizing deducts raw drops from `MaterialStorage` with zero negative counts and respects the `>= 1` discount floor.
