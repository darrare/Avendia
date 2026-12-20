> **Summary:** Defines the 10-slot paper-doll, slot-match highlighting, simulated Effective Damage/Defense equip diff, character-driven Drop Rate / Drop Rarity formula, bell-curve base rolls, and the craft-only / drop-only / dual-source item split; read this when modifying items, loot tables, or the paper-doll UI.
> **Code Touchpoints:** `res://data/defs/ItemDef.gd`, `res://data/models/ItemInstance.gd`, `res://systems/items/equipment_slots.gd`, `res://systems/items/loot_roller.gd`, `res://systems/items/loot_table.gd`, `res://ui/inventory/`

# Items, Paper-Doll & Character-Driven Loot

*Affix pools and Legendary Efficiency effects live in [`affixes.md`](affixes.md). Crafting recipes/upgrades live in [`crafting_bench.md`](crafting_bench.md); Masterworking, Gem Socketing, and Salvage live in [`anvil.md`](anvil.md). Individual item stat/cost numbers live canonically in `res://data/defs/`.*

## 1. Core Rules & Formulas

### Symmetrical 10-Slot Layout (`4 Left / 4 Right / 2 Bottom`)
* **Left Column (Universal Armor):** `slot_helmet` (`1.0x`), `slot_chest` (`1.4x` — up to `2` Gem Sockets), `slot_pants` (`1.2x`), `slot_boots` (`0.8x` — exclusive `MOVE_SPEED`/`JUMP_HEIGHT`).
* **Right Column (Universal Accessories / Offense):** `slot_gloves` (`0.7x` — `AOE_RADIUS`), `slot_amulet` (`ALL_STATS` base + up to `2` Gem Sockets), `slot_ring_1` (`CRIT_CHANCE` base + up to `2` Gem Sockets), `slot_ring_2` (`CRIT_CHANCE` base + up to `2` Gem Sockets).
* **Bottom Row (Archetype Weapons):** `slot_mainhand` (Warrior Greatsword/Battleaxe; Mage Staff/Wand — `WEAPON_ATK`, up to `2` Gem Sockets), `slot_offhand` (Warrior Shield `ARMOR`; Mage Spellbook/Focus `WEAPON_ATK`).
* *(Max `2` Gem Sockets per eligible slot, `8` total across a character loadout; see [`anvil.md`](anvil.md).)*
* Ring templates use `slot_type = &"slot_ring"` in `EquipmentSlots.gd`, fitting either `slot_ring_1` or `slot_ring_2`.

### Right-Skewed Bell-Curve Base Roll
Each `ItemDef` defines `[base_min, base_max]`. Percentile $p \in [0.0, 1.0]$ uses a 3-dice Irwin-Hall approximation shifted upward by **Luck**:
$$p_{\text{raw}} = \frac{U_1 + U_2 + U_3}{3}, \quad p_{\text{final}} = \text{clamp}\Big(p_{\text{raw}}^{1 / (1 + \text{Luck} \times 0.005)},\; 0.0,\; 1.0\Big)$$

### Per-Mob Base Loot Tables & Character-Driven Drop Rarity Formula
Each mob's `LootTable` lists **base item IDs only** (never pre-baked rarities). Higher-level item templates have stronger `[base_min, base_max]` base stats. When a mob dies, drops resolve in two character-driven steps (filtered to the active character's class; physical loot flies to the player before collection):
1. **Drop Check (`DROP_RATE` — scaled by `INT`):** `final_drop_chance = entry_base_chance * (1.0 + drop_rate_bonus)` (`drop_rate_bonus` comes from `INT`, gear, potions, and the Bestiary Monolith — `INT` affects **drop frequency & rare gather procs**, *not* rarity color).
2. **Rarity & Quality Roll (Driven by `DROP_RARITY` Score $R$):**
   * $R$ aggregates `DROP_RARITY` gear/potions, Bestiary Monolith bonuses, and boss bonuses (`R ≈ 0` fresh character; `R ≈ 100` strong endgame Zone 1 character; **`INT` does not feed $R$**).
   * Probabilities are evaluated **top-down** (Legendary -> Epic -> Rare -> Uncommon -> Common remainder):
     $$P(\text{Legendary}) = \text{clamp}\big(0.00001 \times (1 + R \times 0.09),\; 0.0,\; 0.05\big) \quad (0.001\% \to 0.01\% \text{ at } R=100)$$
     $$P(\text{Epic}) = \text{clamp}\big(0.003 \times (1 + R \times 0.09),\; 0.0,\; 0.25\big) \quad (0.3\% \to 3.0\% \text{ at } R=100)$$
     $$P(\text{Rare}) = \text{clamp}\big(0.015 \times (1 + R \times 0.07),\; 0.0,\; 0.45\big) \quad (1.5\% \to 12.0\% \text{ at } R=100)$$
     $$P(\text{Uncommon}) = \text{clamp}\big(0.18 \times (1 + R \times 0.015),\; 0.0,\; 0.50\big) \quad (18\% \to 45\% \text{ at } R=100)$$
     $$P(\text{Common}) = \max\big(0.0,\; 1.0 - \text{sum of higher rolls}\big)$$
   * **Boss Rarity Bonuses (`boss_rarity_bonus` added to $R$):**
     * **Zone 0 Tutorial Elite (`boss_z0_elite`):** `+25` to $R$, guarantees **Uncommon+** quality.
     * **Zone Mini-Bosses (e.g., `Suncrest Moth`, `Ironbark Goliath`):** `+45` to $R$, guarantees **Rare+** quality.
     * **Zone Gatekeeper Bosses (e.g., `Sylvanus`):** **`+100`** to $R$ at Tier 1 (plus **`+15` per extra Boss Tier**, `T2–T10`; see [`bestiary_monolith.md`](bestiary_monolith.md)), guarantees **Rare+** quality while still scaling with character $R$.
   * **Stat Roll Quality:** Base and affix percentiles shift upward with `LUCK` via the bell-curve formula above.
* **Affix Counts by Rarity:** Common (`0`), Uncommon (`1–2`), Rare (`3`), Epic (`4–5`), Legendary (**Drop-Only**, `5` standard + `1` Legendary Efficiency Affix).
* **Crafted Quality Contrast:** Crafted item quality never reads `DROP_RARITY` / `LUCK`; it uses **Crafting Bench upgrades**, **Craftsmanship Mastery**, and **slotted Catalysts** ([`crafting_bench.md`](crafting_bench.md)).

### Item Acquisition Split (`~10` Items / Slot Across the Game)
Across Zones 1–4, each of the `10` equipment slots targets **`~10` distinct item templates**, distributed roughly **evenly across three acquisition types**:
* **Craft-Only (`~33%`):** Crafted exclusively at the **Crafting Bench** (deterministic progression anchors, e.g., Copper-reinforced starter pieces).
* **Drop-Only (`~33%`):** Iconic chase items from specific mob loot tables and mini-bosses (big power spikes that carry players through multiple maps before replacement).
* **Both Craft & Drop (`~33%`):** Core templates available both from mob drops and Crafting Bench recipes.

### Zone 1 Equipment Acquisition Roster (`res://data/defs/items/` — Canonical Stats)
* **Craft-Only (Copper & Artisan Anchors):** `item_z1_copper_helm` (Copper-Plated Cap), `item_z1_copper_shield` (Copper-Rimmed Buckler), `item_z1_copper_band` (Copper Signet Ring), `item_z1_craft_gloves` (Forager's Grips).
* **Quest-Only (Per-Character Milestone Reward):** `item_z1_quest_helm` (**Canopy Warden's Helm** — strong pre-defined helmet rewarded by a **Yellow** character quest between `50%–80%` through Zone 1; Zone 2 introduces dropped hats).
* **Both Craft & Drop (Core Greenhollow Set):** `item_z1_greatsword` (Heartwood Claymore), `item_z1_staff` (Sunpetal Conduit Staff), `item_z1_offhand_tome` (Herbalist's Grimoire), `item_z1_chest` (Resin-Laced Brigandine), `item_z1_pants` (Orchardweave Leggings), `item_z1_boots` (Dewstep Boots), `item_z1_amulet` (Amberleaf Pendant), `item_z1_ring` (Sunpetal Band).
* **Drop-Only Chase Items (High-Impact Zone 1 Spikes — Unique Class IDs):**
  * `item_z1_chase_boots` (**Dewdrop Slippers** — `enemy_z1_wisp`): Elevated `MOVE_SPEED` / `JUMP_HEIGHT` ceiling.
  * `item_z1_chase_ring` (**Sap-Heart Band** — `enemy_z1_sapling`): High `LIFE_ON_HIT` / sustain chase ring.
  * `item_z1_chase_blade` (**Amber Fang Blade** — Warrior, `enemy_z1_hornet`): High-`WEAPON_ATK` Zone 1 chase sword.
  * `item_z1_chase_staff` (**Amber Prism Staff** — Mage, `enemy_z1_hornet`): High-`WEAPON_ATK` Zone 1 chase staff.
  * `item_z1_chase_amulet` (**Suncrest Charm** — `M11` Mini-Boss *Suncrest Moth*): Big `DROP_RARITY` / `MOVE_SPEED` charm.
  * `item_z1_chase_shield` (**Goliath's Barkward** — Warrior, `M12` Mini-Boss *Ironbark Goliath*): Strong defensive off-hand chase shield.
  * `item_z1_chase_codex` (**Rootbound Codex** — Mage, `M12` Mini-Boss *Ironbark Goliath*): Strong offensive off-hand chase codex.

### Simulated Effective Damage & Defense Comparison
When comparing any candidate item against the equipped item in that slot, `CombatCalculator.gd` simulates swapping the item and displays:
* **`Δ Effective Damage %`:** Net simulated DPS / hit-output delta across `ATK`, `CRIT_CHANCE`, `CRIT_DMG`, `HASTE`, `FIRST_STRIKE_DMG`, Attack/Cast Speed, and `STR`/`INT`/`DEX`/`WIS`.
* **`Δ Effective Defense %`:** Net simulated EHP delta across `VIT`/Max HP, `Armor`, `Magic Res`, and `Damage Reduction`.
* **Full-Stat Diff:** Also lists exact **`+` / `-` deltas across ALL stats** (never just Armor).

## 2. UI Layout & Interaction Flow
* **Paper-Doll Panel:** Symmetrical `4 Left / 4 Right / 2 Bottom` layout (`res://ui/inventory/`). Hovering/selecting shows base roll percentile, acquisition tag (`Craft` / `Drop` / `Both`), rarity border, affixes, Masterwork level/milestones, and Gem Sockets.
* **Slot-Match Highlighting:** Selecting any slot on the paper-doll **highlights all matching-slot items in `ItemBag`** for instant comparison.
* **Equip / Swap:** Clicking a bag item equips it into its valid slot (moving the replaced item back to `ItemBag`).

## 3. Data & Save Persistence
* **Templates (`.tres`, read-only):** `ItemDef.gd` (`slot_type`, `zone_tier`, `acquisition_mode`, `craft_cost`, `craft_gold`, `masterwork_reagent_id`, `is_percent_base()`). Numerical base ranges and costs live solely in `.tres` files.
* **Runtime Model (`ItemInstance.gd` -> `to_dict()` / `from_dict()`):** `item_def_id`, `zone_tier`, rolled base value/percentile, rarity, affix array, `masterwork_level`, `milestone_affix_indices`, `socketed_gem_ids`, `invested_materials`.
* **Storage Owner:** Equipped gear on `CharacterData.equipment`; unequipped gear in per-character `ItemBag` (`48` slots) or `AccountData.bank` (`96` slots) ([`bank_and_potions.md`](bank_and_potions.md)).

## 4. Cross-System Hooks
* **`CombatCalculator.gd`:** Powers both live combat stats and simulated Effective Damage/Defense equip diffs ([`../master_spec.md`](../master_spec.md)).
* **Anvil / Field Auto-Salvage:** Uses `loot_filter_max_rarity` for ground-filtered Field Auto-Salvage ([`cross_system_features.md`](cross_system_features.md), [`anvil.md`](anvil.md)) and `zone_tier` for Legendary Zone Essence refunds. Newly crafted gear always starts at `mw_level = 0`.
* **Zone Loot Tables:** Mob tables in [`../Zones/zone_1.md`](../Zones/zone_1.md) reference base item IDs only.

## 5. Edge Cases & Acceptance Criteria
* Ring templates (`&"slot_ring"`) equip cleanly into either `slot_ring_1` or `slot_ring_2`.
* Equipping a candidate item previews **both** Effective Damage/Defense % and full-stat `+`/`-` deltas across all stats.
* Drop-only items never appear in the Crafting Bench; craft-only items never appear in mob `LootTable`s.
* Raising `DROP_RARITY` ($R$) visibly increases Rare/Epic/Legendary odds without needing to change maps.
* Full `ItemInstance` round-trip preserves `zone_tier`, sockets, milestones, and invested materials (`SAVE_VERSION = 4`).
