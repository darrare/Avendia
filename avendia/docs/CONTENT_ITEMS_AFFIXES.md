# Modular Equipment, Affixes, Potions & Crafting Specification (`CONTENT_ITEMS_AFFIXES.md`)

## 1. Equipment Architecture & Bell-Curve Rolling (`ItemDef` & `ItemInstance`)

### Symmetrical 10-Slot Layout (`4 Left / 4 Right / 2 Bottom`)
* **Left Column (Universal Armor — Primary Base Stat: `ARMOR` & `MAGIC_RES`)**:
  1. `slot_helmet` (**Helmet**): Balanced Armor + Magic Res (`1.0x` base).
  2. `slot_chest` (**Chestplate**): Highest Armor + Magic Res scalar (`1.4x` Helmet).
  3. `slot_pants` (**Pants**): High Armor + Magic Res scalar (`1.2x` Helmet).
  4. `slot_boots` (**Boots**): Light Armor (`0.8x` Helmet) + **Exclusive Mobility Affixes** (`Move Speed %`, `Jump Height %`).
* **Right Column (Universal Accessories/Offense)**:
  5. `slot_gloves` (**Gloves**): Light Armor (`0.7x` Helmet) + **Exclusive `AoE Radius %`** affix access.
  6. `slot_amulet` (**Amulet**): Base `ALL_STATS` implicit + **2 Gem Sockets** + Utility/Offense affixes.
  7. `slot_ring_1` (**Ring 1**): Base `Crit Chance %` or `Resource Regen %` implicit + **1 Gem Socket**.
  8. `slot_ring_2` (**Ring 2**): Base `Crit Chance %` or `Resource Regen %` implicit + **1 Gem Socket**.
* **Bottom Row (Archetype Weapons — Primary Base Stat: `WEAPON_ATK`)**:
  9. `slot_mainhand` (**Main-Hand Weapon**):
     * **Warrior**: Greatsword / Battleaxe (`STR`, high base hit, `1.0x` attack speed).
     * **Mage**: Arcane Staff / Wand (`INT`, spell power base, `1.10x` cast speed).
     * *(Rogue Daggers & Archer Longbows reserved in `FUTURE_EXPANSION.md`)*.
  10. `slot_offhand` (**Off-Hand / Class Artifact**):
      * **Warrior**: Tower Shield / Warbanner (`+Damage Reduction %` or `+Rage Gen %` implicit).
      * **Mage**: Spellbook / Mana Focus (`+Max Mana` or `+AoE Radius %` implicit).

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
2. **Timber & Planks** (`mat_orchard_log`, `mat_amber_sap`, `mat_treated_plank`)
3. **Ores & Bars** *(Unlocked in Zone 2 Ironpeak Crags)*
4. **Hides & Trophies** *(Unlocked in Zone 3 Skywatch Highlands)*
5. **Monster Drops** (`mat_slime_gel`, `mat_pollen_dust`, `mat_amber_honey`)
6. **Masterwork & Reroll Catalysts** (`cat_verdant_essence` [Z1], plus Z2–Z4 catalysts later)

### Unified Crafting Anvil & Boss Augments
* **Free-Will Crafting**: Unlimited crafting gated strictly by materials and gold (zero time-gated crafting charges).
* **Base Roll Ceiling**: Standard crafted gear rolls between the **25th and 75th percentile** (`p \in [0.25, 0.75]`).
* **Boss Crafting Augments**: Defeating **Sylvanus** (and future bosses) drops permanent **Crafting Augments / Blueprints** (`aug_zone1_greenhollow`) that unlock the **76th–100th percentile** (`p \in [0.76, 1.00]`) for that zone's Anvil recipes.

### Masterworking (`+1` to `+20`) Cost & Spike Curve
* **Base Stat Scaling**: `+3%` base stat per Masterwork level (`+60%` total at `+20`).
* **Exponential Material Curve**: Requires `1, 2, 4, 8` zone reagents (`mat_herbal_resin` / `mat_treated_plank`) for `+1..+4`, resetting to `1, 2, 4, 8` at the next zone's material tier for `+6..+9`, `+11..+14`, and `+16..+19`.
* **Milestone Spikes (`+5, +10, +15, +20`)**:
  * Costs `1` Zone Catalyst (`cat_verdant_essence` for `+5`) + `10` refined zone reagents (`mat_herbal_resin` / `mat_treated_plank`).
  * Grants a **`+20%` additive boost** to **one randomly selected affix** on the item.
  * **Milestone Reroll**: Costs `1` Zone Catalyst + Gold at the Anvil to reassign a `+5/+10/+15/+20` spike to a different affix.

### Salvage Refund Rules
* **Base Materials**: Dismantling any crafted or Masterworked item refunds **`floor(invested_base_materials * 0.75)`** (up to `100%` with future Enchanting upgrades).
* **Milestone Reroll Catalysts**: Consumed permanently on reroll and **never refunded** on salvage.
* **Duplicate Legendary Salvage**: Salvaging any Legendary item yields **`1` Zone Catalyst** (`cat_verdant_essence` in Zone 1) in addition to base materials.

---

## 6. Zone 1 Starter Gear & Crafting Recipes (`T1` Greenhollow Set)

| Item ID | Name | Slot | Archetype | Base Stat Range | Craft Recipe (Greenhollow Anvil) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `item_z1_greatsword` | **Heartwood Claymore** | Main-Hand | Warrior | `18–28 ATK` | `6 Treated Plank` + `4 Herbal Resin` |
| `item_z1_staff` | **Sunpetal Conduit Staff** | Main-Hand | Mage | `17–26 ATK` | `5 Treated Plank` + `4 Pollen Dust` |
| `item_z1_offhand_shield` | **Ironbark Buckler** | Off-Hand | Warrior | `10–16 ARM` | `5 Treated Plank` + `3 Slime Gel` |
| `item_z1_offhand_tome` | **Herbalist's Grimoire** | Off-Hand | Mage | `8–14 ATK` | `4 Herbal Resin` + `4 Pollen Dust` |
| `item_z1_helm` | **Meadowguard Cap** | Helmet | Universal | `12–18 ARM` | `4 Herbal Resin` + `2 Slime Gel` |
| `item_z1_chest` | **Resin-Laced Brigandine** | Chestplate | Universal | `18–26 ARM` | `6 Treated Plank` + `5 Herbal Resin` |
| `item_z1_pants` | **Orchardweave Leggings** | Pants | Universal | `15–22 ARM` | `5 Herbal Resin` + `3 Treated Plank` |
| `item_z1_boots` | **Dewstep Boots** | Boots | Universal | `10–15 ARM` | `4 Herbal Resin` + `4 Slime Gel` |
| `item_z1_gloves` | **Forager's Grips** | Gloves | Universal | `9–14 ARM` | `4 Treated Plank` + `3 Pollen Dust` |
| `item_z1_amulet` | **Amberleaf Pendant** | Amulet | Universal | `+3–6 ALL` | `3 Herbal Resin` + `1 Verdant Essence` |
| `item_z1_ring` | **Sunpetal Band** | Ring 1/2 | Universal | `+2–5% CRIT` | `3 Treated Plank` + `2 Amber Honey` |

---

## 7. Godot `.tres` & Explicit JSON Serialization Schemas (Phase 3)
```gdscript
# res://data/defs/ItemDef.gd
class_name ItemDef
extends Resource

@export var id: StringName
@export var display_name: String
@export var slot_type: StringName # &"slot_helmet", &"slot_mainhand", etc.
@export var required_archetype: StringName = &"" # Empty = Universal
@export var zone_tier: int = 1 # 1..4
@export var base_stat_type: StringName # &"ARMOR", &"WEAPON_ATK", &"ALL_STATS"
@export var base_min: float = 10.0
@export var base_max: float = 20.0
@export var gem_sockets: int = 0
```

```gdscript
# res://data/defs/AffixDef.gd
class_name AffixDef
extends Resource

@export var id: StringName
@export var display_name: String
@export var stat_key: StringName # Maps directly to CombatCalculator keys
@export var is_legendary_efficiency: bool = false
@export var tier1_min: float = 0.0
@export var tier1_max: float = 0.0
@export var zone_scaling_mode: StringName = &"LINEAR" # &"LINEAR" (1x..3x) or &"TEMPO" (1x..1.75x)
@export var allowed_slots: Array[StringName] = []
```

```gdscript
# res://data/defs/PotionDef.gd
class_name PotionDef
extends Resource

@export var id: StringName # e.g., &"pot_atk_t1"
@export var display_name: String
@export var rank: int = 1
@export var duration_seconds: float = 300.0
@export var stat_bonuses: Dictionary = {} # e.g., { "FLAT_ATK": 6.0 }
@export var craft_cost: Dictionary = {} # e.g., { "mat_sunpetal": 30, "mat_slime_gel": 5 }
```

```gdscript
# res://data/models/ItemInstance.gd
class_name ItemInstance
extends RefCounted

var uuid: String = ""
var def_id: StringName = &""
var rarity: StringName = &"COMMON" # COMMON, UNCOMMON, RARE, EPIC, LEGENDARY
var base_percentile: float = 0.5 # 0.0 to 1.0 (immutable after drop/craft)
var rolled_base_value: float = 0.0
var standard_affixes: Array[Dictionary] = [] # [{ "affix_id": String, "value": float, "spike_count": int }]
var legendary_affix_id: StringName = &""
var masterwork_level: int = 0 # 0..20
var socketed_gem_ids: Array[StringName] = []
var invested_materials: Dictionary = {} # { "mat_herbal_resin": 12 } for 75%-100% salvage refund

func to_dict() -> Dictionary:
	return {
		"uuid": uuid,
		"def_id": String(def_id),
		"rarity": String(rarity),
		"base_percentile": base_percentile,
		"rolled_base_value": rolled_base_value,
		"standard_affixes": standard_affixes.duplicate(true),
		"legendary_affix_id": String(legendary_affix_id),
		"masterwork_level": masterwork_level,
		"socketed_gem_ids": socketed_gem_ids.map(func(id: StringName) -> String: return String(id)),
		"invested_materials": invested_materials.duplicate(true)
	}

static func from_dict(data: Dictionary) -> ItemInstance:
	var inst := ItemInstance.new()
	inst.uuid = data.get("uuid", "")
	inst.def_id = StringName(data.get("def_id", ""))
	inst.rarity = StringName(data.get("rarity", "COMMON"))
	inst.base_percentile = float(data.get("base_percentile", 0.5))
	inst.rolled_base_value = float(data.get("rolled_base_value", 0.0))
	inst.standard_affixes = data.get("standard_affixes", []).duplicate(true)
	inst.legendary_affix_id = StringName(data.get("legendary_affix_id", ""))
	inst.masterwork_level = int(data.get("masterwork_level", 0))
	for gem_str in data.get("socketed_gem_ids", []):
		inst.socketed_gem_ids.append(StringName(gem_str))
	inst.invested_materials = data.get("invested_materials", {}).duplicate(true)
	return inst
```
