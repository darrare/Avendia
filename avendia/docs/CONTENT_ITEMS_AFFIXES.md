# Modular Equipment, Affixes, Potions & Crafting Specification (`CONTENT_ITEMS_AFFIXES.md`)

## 1. Equipment Architecture & Bell-Curve Rolling (`ItemDef` & `ItemInstance`)

### Symmetrical 10-Slot Layout (`4 Left / 4 Right / 2 Bottom`)
*(Implementation note: `ItemDef` currently stores a single `base_stat_type` per item—dual `ARMOR` + `MAGIC_RES`, secondary off-hand implicits, and weapon speed multipliers below are design targets/planned extensions. Ring item templates use `slot_type = &"slot_ring"` in `EquipmentSlots.gd`, which fits both `slot_ring_1` and `slot_ring_2`.)*
* **Left Column (Universal Armor — Current Z1 base: `ARMOR`; planned: `ARMOR` & `MAGIC_RES`)**:
  1. `slot_helmet` (**Helmet**): Balanced Armor + Magic Res (`1.0x` base).
  2. `slot_chest` (**Chestplate**): Highest Armor + Magic Res scalar (`1.4x` Helmet).
  3. `slot_pants` (**Pants**): High Armor + Magic Res scalar (`1.2x` Helmet).
  4. `slot_boots` (**Boots**): Light Armor (`0.8x` Helmet) + **Exclusive Mobility Affixes** (`Move Speed %`, `Jump Height %`).
* **Right Column (Universal Accessories/Offense)**:
  5. `slot_gloves` (**Gloves**): Light Armor (`0.7x` Helmet) + **Exclusive `AoE Radius %`** affix access.
  6. `slot_amulet` (**Amulet**): Base `ALL_STATS` implicit + **2 Gem Sockets** + Utility/Offense affixes.
  7. `slot_ring_1` (**Ring 1**): Base `CRIT_CHANCE` (or planned `RESOURCE_GEN`) implicit + **1 Gem Socket**.
  8. `slot_ring_2` (**Ring 2**): Base `CRIT_CHANCE` (or planned `RESOURCE_GEN`) implicit + **1 Gem Socket**.
* **Bottom Row (Archetype Weapons — Primary Base Stat: `WEAPON_ATK`, or `ARMOR` on shields)**:
  9. `slot_mainhand` (**Main-Hand Weapon**):
     * **Warrior**: Greatsword / Battleaxe (`STR`, high base hit; planned `1.0x` attack speed).
     * **Mage**: Arcane Staff / Wand (`INT`, spell power base; planned `1.10x` cast speed).
     * *(Rogue Daggers & Archer Longbows reserved in `../Future/FUTURE_EXPANSION.md`)*.
  10. `slot_offhand` (**Off-Hand / Class Artifact**):
      * **Warrior**: Tower Shield / Warbanner (Z1 base: `ARMOR`; planned `+Damage Reduction %` or `+Rage Gen %` implicit).
      * **Mage**: Spellbook / Mana Focus (Z1 base: `WEAPON_ATK`; planned `+Max Mana` or `+AoE Radius %` implicit).

### Right-Skewed Bell-Curve Base Roll Formula
* Every item template (`ItemDef`) defines `[base_min, base_max]`.
* On drop, roll percentile $p \in [0.0, 1.0]$ using a **3-dice Irwin-Hall approximation** shifted upward by **Luck**:
  $$p_{\text{raw}} = \frac{U_1 + U_2 + U_3}{3}, \quad p_{\text{final}} = \text{clamp}\Big(p_{\text{raw}}^{1 / (1 + \text{Luck} \times 0.005)},\; 0.0,\; 1.0\Big)$$
* **Rarity Tier Affix Counts**:
  * **Common (White)**: `0` affixes (salvage fodder).
  * **Uncommon (Green)**: `1–2` standard affixes.
  * **Rare (Blue)**: `3` standard affixes.
  * **Epic (Purple)**: `4–5` standard affixes.
  * **Legendary (Orange)**: `5` standard affixes + **`1` Legendary Efficiency Affix**.

---

## 2. Standard Stat Affix Pools (`AffixDef`)
* **Zone Tier Scaling Modes**:
  * `LINEAR`: Scales by `1.0x` (Zone 1), `1.5x` (Zone 2), `2.2x` (Zone 3), `3.0x` (Zone 4).
  * `TEMPO`: Scales sub-linearly by `1.0x` (Zone 1), `1.25x` (Zone 2), `1.5x` (Zone 3), `1.75x` (Zone 4) to prevent trivializing multiplicative caps and `>100%` Mega-Crit thresholds early.

### Bucket A: Core Attributes (Eligible on All 10 Slots)

| Affix ID | Stat Key | T1 Roll Range | Scaling Mode | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `affix_str` | `STR` | `+4 to +10` | `LINEAR` | Scales Physical Damage, Armor & Gathering Yield %. |
| `affix_dex` | `DEX` | `+4 to +10` | `LINEAR` | Scales Attack/Cast Speed % & Gathering Speed %. |
| `affix_int` | `INT` | `+4 to +10` | `LINEAR` | Scales Magical Damage, Crit Chance % & Rare Drop Chance %. |
| `affix_wis` | `WIS` | `+4 to +10` | `LINEAR` | Scales Resource Regen, Haste % & Bonus Gather Proc %. |
| `affix_vit` | `VIT` | `+6 to +14` | `LINEAR` | Scales pure Max HP. |

### Bucket B: Combat Secondaries

| Affix ID | Stat Key | T1 Roll Range | Scaling Mode | Eligible Slots |
| :--- | :--- | :--- | :--- | :--- |
| `affix_crit_chance` | `CRIT_CHANCE` | `+3.0% to +7.0%` | `TEMPO` | Main-Hand, Off-Hand, Gloves, Helmet, Rings, Amulet |
| `affix_crit_dmg` | `CRIT_DMG` | `+8.0% to +18.0%` | `LINEAR` | Main-Hand, Off-Hand, Gloves, Amulet |
| `affix_haste` | `HASTE` | `+3.0% to +7.0%` | `TEMPO` | Helmet, Gloves, Rings, Amulet, Off-Hand |
| `affix_boss_dmg` | `BOSS_DMG` | `+5.0% to +12.0%` | `LINEAR` | Main-Hand, Off-Hand, Rings, Amulet |
| `affix_exec_dmg` | `EXECUTE_DMG` (`<30% HP`) | `+8.0% to +18.0%` | `LINEAR` | Main-Hand, Off-Hand, Gloves |
| `affix_aoe_rad` | `AOE_RADIUS` | `+6.0% to +14.0%` | `TEMPO` | **Exclusive**: Gloves, Main-Hand, Off-Hand |
| `affix_res_gen` | `RESOURCE_GEN` | `+6.0% to +14.0%` | `TEMPO` | Helmet, Chestplate, Off-Hand, Rings, Amulet |
| `affix_dmg_red` | `DAMAGE_REDUCTION` | `+2.0% to +5.0%` | `TEMPO` | Chestplate, Pants, Helmet, Off-Hand |
| `affix_loh` | `LIFE_ON_HIT` | `+4 to +12` | `LINEAR` | Main-Hand, Gloves, Rings |

### Bucket C: Utility & Account Secondaries
*(Note: Offline efficiency is removed from gear affixes and locked to a clean 10% base rate).*

| Affix ID | Stat Key | T1 Roll Range | Scaling Mode | Eligible Slots |
| :--- | :--- | :--- | :--- | :--- |
| `affix_luck` | `LUCK` | `+4 to +10` | `LINEAR` | Helmet, Amulet, Rings, Off-Hand |
| `affix_exp` | `EXP_GAIN` | `+4.0% to +10.0%` | `TEMPO` | Helmet, Amulet, Rings |
| `affix_gold` | `GOLD_FIND` | `+6.0% to +15.0%` | `LINEAR` | Chestplate, Pants, Boots, Rings |
| `affix_move_spd` | `MOVE_SPEED` | `+5.0% to +12.0%` | `TEMPO` | **Exclusive**: Boots |
| `affix_jump_hgt` | `JUMP_HEIGHT` | `+5.0% to +12.0%` | `TEMPO` | **Exclusive**: Boots |

---

## 3. Legendary Efficiency Affixes (Vertical Slice Pool — 8 Active)
*Available on **all 10 gear slots** when an item drops as Legendary rarity. Capped at **1 active instance per unique Legendary ID** across equipped gear.*

1. `leg_univ_overcrit` (**Precision Overflow**): Mega-Crits restore `6` primary resource (`Rage` or `Mana`) (`1.0s` internal cooldown).
2. `leg_univ_mobility` (**Fleetfoot Rhythm**): Using your mobility/dash skill reduces all other active skill cooldowns by `1.2s`.
3. `leg_univ_execute` (**Reaper's Momentum**): Killing an enemy below `30%` HP grants `+20%` Move Speed and `+15%` Attack/Cast Speed for `3.0s`.
4. `leg_univ_boss_opener` (**Vanguard's Opening**): Your first skill hit against a Boss or Elite deals `+45%` bonus damage and applies `10%` vulnerability for `5.0s`.
5. `leg_univ_sustain` (**Aegis Conversion**): `15%` of overhealing from Life on Hit converts into a temporary shield up to `20%` Max HP.
6. `leg_univ_gather` (**Prospector's Instinct**): In **Gather Mode**, every 5th gather tick triggers an instant double-yield burst (`+100%` materials).
7. `leg_war_rage_dump` (**Seismic Overdrive** — *Warrior*): Spending `50+` Rage within `3.0s` triggers a `180x90 px` shockwave dealing `120%` STR Physical.
8. `leg_mag_mana_window` (**Arcane Equilibrium** — *Mage*): Casting a spell while above `75%` Mana increases its damage by `+30%`; casting below `25%` Mana refunds `35%` of its cost.

---

## 4. Auto-Potion Belt & Exponential Material Sinks (`PotionDef`)
* **Auto-Potion Belt (`2` Free Slots, `3rd` Unlockable)**: Players assign stackable potions to belt slots. Whenever an assigned potion's duration ends (online or during `GameClock.gd` offline ticks), `1` potion is consumed automatically.
* **Forever-Useful Material Scaling**: Low-tier materials like `mat_sunpetal` and `mat_dewcap_shroom` scale into higher-rank potions and upward material transmutation so early-game gathering nodes remain valuable indefinitely.

### Zone 1 Auto-Potions (Brewed at Greenhollow Cauldrons)

| Potion ID | Name | Rank | Duration | Effect | Craft Cost (Greenhollow Cauldron) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `pot_atk_t1` | **Sunpetal Draught** | Rank I | `5 min` | `+6` Flat Base ATK | `30x Sunpetal` + `5x Slime Gel` |
| `pot_atk_t2` | **Concentrated Sunpetal Elixir** | Rank II | `5 min` | `+18` Flat Base ATK | `150x Sunpetal` + `20x Pollen Dust` |
| `pot_exp_t1` | **Dewcap Study Tonic** | Rank I | `10 min` | `+10%` EXP Gain | `35x Dewcap Mushroom` + `8x Slime Gel` |
| `pot_luck_t1` | **Four-Leaf Tincture** | Rank I | `10 min` | `+15` Luck | `40x Dewcap Mushroom` + `10x Amber Honey` |
| `pot_gather_t1` | **Forager's Cordial** | Rank I | `10 min` | `+15%` Gathering Speed & Yield | `30x Sunpetal` + `15x Orchard Log` |

---

## 5. Material Storage, Unified Anvil, Masterworking & Salvage

### Categorized Account Material Storage Bank
1. **Herbs & Essences** (`mat_sunpetal`, `mat_dewcap_shroom`, `mat_herbal_resin`)
2. **Timber & Planks** (`mat_orchard_log`, `mat_amber_sap` *(dropped by Orchard Pine Tree; reserved for future recipes)*, `mat_treated_plank`)
3. **Ores & Bars** *(Unlocked in Zone 2 Ironpeak Crags)*
4. **Hides & Trophies** *(Unlocked in Zone 3 Skywatch Highlands)*
5. **Monster Drops** (`mat_slime_gel`, `mat_pollen_dust`, `mat_amber_honey`)
6. **Masterwork & Reroll Catalysts** (`cat_verdant_essence` [Z1], plus Z2–Z4 catalysts later)

### Unified Crafting Anvil & Boss Augments
* **Free-Will Crafting**: Unlimited crafting gated strictly by materials and gold (zero time-gated crafting charges).
* **Base Roll Ceiling**: Standard crafted gear rolls between the **25th and 75th percentile** ($p \in [0.25, 0.75]$).
* **Boss Crafting Augments**: Defeating **Sylvanus** (and future bosses) drops permanent **Crafting Augments / Blueprints** (`aug_zone1_greenhollow`) that raise that zone's Anvil ceiling to the **100th percentile** ($p \in [0.25, 1.00]$).

### Masterworking (`+1` to `+20`) Cost & Spike Curve
* **Base Stat Scaling**: `+3%` base stat per Masterwork level (`+60%` total at `+20`).
* **Exponential Material Curve**: Requires `1, 2, 4, 8` zone reagents (each item's `masterwork_reagent_id`: `mat_herbal_resin` or `mat_treated_plank`) for `+1..+4`, resetting to `1, 2, 4, 8` at the next zone's material tier for `+6..+9`, `+11..+14`, and `+16..+19`.
* **Milestone Spikes (`+5, +10, +15, +20`)**:
  * Costs `1` Zone Catalyst (`cat_verdant_essence` for `+5`) + `10` refined zone reagents (`masterwork_reagent_id`).
  * Grants a **`+20%` additive boost** to **one randomly selected affix** on the item.
  * **Milestone Reroll**: Costs `1` Zone Catalyst + **`200 Gold`** at the Anvil (`MasterworkRules.REROLL_GOLD`) to reassign a `+5/+10/+15/+20` spike to a different affix.

### Salvage Refund Rules
* **Base Materials**: Dismantling any crafted or Masterworked item refunds **`floor(invested_base_materials * 0.75)`** (up to `100%` with future Enchanting upgrades).
* **Milestone Reroll Catalysts**: Consumed permanently on reroll and **never refunded** on salvage.
* **Duplicate Legendary Salvage**: Salvaging any Legendary item yields **`1` Zone Catalyst** (`cat_verdant_essence` in Zone 1) in addition to base materials.

---

## 6. Zone 1 Starter Gear & Crafting Recipes (`T1` Greenhollow Set)

*(All recipes below also cost `50 Gold` at the Greenhollow Anvil.)*

| Item ID | Name | Slot (`ItemDef.slot_type`) | Archetype | Base Stat Range | Craft Recipe (Greenhollow Anvil) | Masterwork Reagent |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `item_z1_greatsword` | **Heartwood Claymore** | `slot_mainhand` | Warrior | `18–28 ATK` | `6 Treated Plank` + `4 Herbal Resin` | `mat_treated_plank` |
| `item_z1_staff` | **Sunpetal Conduit Staff** | `slot_mainhand` | Mage | `17–26 ATK` | `5 Treated Plank` + `4 Pollen Dust` | `mat_treated_plank` |
| `item_z1_offhand_shield` | **Ironbark Buckler** | `slot_offhand` | Warrior | `10–16 ARM` | `5 Treated Plank` + `3 Slime Gel` | `mat_treated_plank` |
| `item_z1_offhand_tome` | **Herbalist's Grimoire** | `slot_offhand` | Mage | `8–14 ATK` | `4 Herbal Resin` + `4 Pollen Dust` | `mat_herbal_resin` |
| `item_z1_helm` | **Meadowguard Cap** | `slot_helmet` | Universal | `12–18 ARM` | `4 Herbal Resin` + `2 Slime Gel` | `mat_herbal_resin` |
| `item_z1_chest` | **Resin-Laced Brigandine** | `slot_chest` | Universal | `18–26 ARM` | `6 Treated Plank` + `5 Herbal Resin` | `mat_treated_plank` |
| `item_z1_pants` | **Orchardweave Leggings** | `slot_pants` | Universal | `15–22 ARM` | `5 Herbal Resin` + `3 Treated Plank` | `mat_herbal_resin` |
| `item_z1_boots` | **Dewstep Boots** | `slot_boots` | Universal | `10–15 ARM` | `4 Herbal Resin` + `4 Slime Gel` | `mat_herbal_resin` |
| `item_z1_gloves` | **Forager's Grips** | `slot_gloves` | Universal | `9–14 ARM` | `4 Treated Plank` + `3 Pollen Dust` | `mat_treated_plank` |
| `item_z1_amulet` | **Amberleaf Pendant** | `slot_amulet` | Universal | `+3–6 ALL` | `3 Herbal Resin` + `1 Verdant Essence` | `mat_herbal_resin` |
| `item_z1_ring` | **Sunpetal Band** | `slot_ring` *(fits 1/2)* | Universal | `+2–5% CRIT` | `3 Treated Plank` + `2 Amber Honey` | `mat_treated_plank` |

---

## 7. Godot `.tres` & JSON Model Scripts (Canonical Source of Truth)
Do not duplicate GDScript definitions here—read the actual strictly typed files directly:
* `res://data/defs/ItemDef.gd` — Includes `slot_type` (`&"slot_ring"` fits both ring slots), `craft_cost: Dictionary[StringName, int]`, `craft_gold`, `masterwork_reagent_id`, and `is_percent_base()`.
* `res://data/defs/AffixDef.gd` — Includes `LINEAR`/`TEMPO` scaling tables, `description`, `required_archetype`, `params: Dictionary[StringName, float]`, `get_zone_multiplier()`, and `allows_slot()`.
* `res://data/defs/PotionDef.gd` — Uses typed `stat_bonuses: Dictionary[StringName, float]` and `craft_cost: Dictionary[StringName, int]`.
* `res://data/defs/MaterialDef.gd` — Material category and catalyst flag definitions.
* `res://data/models/ItemInstance.gd` — Uses typed `invested_materials: Dictionary[StringName, int]`, tracks `milestone_affix_indices: Array[int]` for rerolls, and implements strict `to_dict()` / `from_dict()` using `SerializationUtil` helpers (no untyped `:=`).
* Rule modules live in `res://systems/items/` (`equipment_slots.gd`, `loot_roller.gd`, `loot_table.gd`, `potion_belt_rules.gd`) and `res://systems/crafting/` (`crafting_rules.gd`, `masterwork_rules.gd`, `salvage_rules.gd`).
