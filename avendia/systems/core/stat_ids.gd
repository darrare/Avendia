class_name StatIds
extends RefCounted
## Canonical stat keys shared by defs, affixes (Phase 3), buffs and CombatCalculator.

# Universal core stats
const STR: StringName = &"STR"
const DEX: StringName = &"DEX"
const INT: StringName = &"INT"
const WIS: StringName = &"WIS"
const VIT: StringName = &"VIT"
const CORE: Array[StringName] = [STR, DEX, INT, WIS, VIT]

# Percent bonuses to core stats (skill-tree passives)
const STR_PCT: StringName = &"STR_PCT"
const DEX_PCT: StringName = &"DEX_PCT"
const INT_PCT: StringName = &"INT_PCT"
const WIS_PCT: StringName = &"WIS_PCT"
const VIT_PCT: StringName = &"VIT_PCT"

# Flat ratings (gear base stats, Phase 3)
const WEAPON_ATK: StringName = &"WEAPON_ATK"
const ARMOR: StringName = &"ARMOR"
const MAGIC_RES: StringName = &"MAGIC_RES"
## Gear base stat type: +N to all five core stats (Amulet implicit). Expanded by
## EquipmentStats into STR..VIT; never read by CombatCalculator directly.
const ALL_STATS: StringName = &"ALL_STATS"
## Flat bonus added to base attack after the weapon/unarmed value (Sunpetal Draught).
const FLAT_ATK: StringName = &"FLAT_ATK"

# Combat secondaries (fractions: 0.05 = 5%)
const CRIT_CHANCE: StringName = &"CRIT_CHANCE"
const CRIT_DMG: StringName = &"CRIT_DMG"
const HASTE: StringName = &"HASTE"
const ATTACK_SPEED: StringName = &"ATTACK_SPEED"
const PHYSICAL_DMG_PCT: StringName = &"PHYSICAL_DMG_PCT"
const MAGICAL_DMG_PCT: StringName = &"MAGICAL_DMG_PCT"
const DAMAGE_REDUCTION: StringName = &"DAMAGE_REDUCTION"
const ARMOR_PCT: StringName = &"ARMOR_PCT"
const MAGIC_RES_PCT: StringName = &"MAGIC_RES_PCT"
const RESOURCE_GEN: StringName = &"RESOURCE_GEN"
const MAX_HP_PCT: StringName = &"MAX_HP_PCT"
## Flat Max HP bonus (Job Web survival bridges).
const MAX_HP: StringName = &"MAX_HP"
const MOVE_SPEED: StringName = &"MOVE_SPEED"
## Flat bonus to the class resource cap (Berserk Roar: +25 Rage).
const MAX_RESOURCE: StringName = &"MAX_RESOURCE"
## Heals this fraction of Max HP per damaging hit dealt (Second Wind).
const LIFE_ON_HIT_PCT: StringName = &"LIFE_ON_HIT_PCT"
## Flat HP healed per damaging hit dealt (gear affix).
const LIFE_ON_HIT: StringName = &"LIFE_ON_HIT"
## Damage bonus vs. bosses (fraction).
const BOSS_DMG: StringName = &"BOSS_DMG"
## Damage bonus vs. targets above 80% HP (fraction; replaces the removed Execute damage).
const FIRST_STRIKE_DMG: StringName = &"FIRST_STRIKE_DMG"
## Cooldown Reduction % - a distinct stat from HASTE (Attack/Cast Speed); combines multiplicatively.
const COOLDOWN_REDUCTION: StringName = &"COOLDOWN_REDUCTION"
## Size bonus for area strikes (fraction; scales hitbox width and height).
const AOE_RADIUS: StringName = &"AOE_RADIUS"

# Utility / account secondaries
## Shifts gear base-roll percentiles upward: p^(1 / (1 + Luck * 0.005)).
const LUCK: StringName = &"LUCK"
## How OFTEN items / rare materials drop (scaled by INT, gear, potions, Monolith). Not rarity.
const DROP_RATE: StringName = &"DROP_RATE"
## Drives loot RARITY weights (gear, potions, Monolith, bosses). INT never feeds it.
const DROP_RARITY: StringName = &"DROP_RARITY"
const EXP_GAIN: StringName = &"EXP_GAIN"
const GOLD_FIND: StringName = &"GOLD_FIND"
const JUMP_HEIGHT: StringName = &"JUMP_HEIGHT"
## Flat px added to the loot magnet's tiny base pickup radius (see GroundDrop).
const PICKUP_RADIUS: StringName = &"PICKUP_RADIUS"

# Gathering / utility
const GATHER_YIELD_PCT: StringName = &"GATHER_YIELD_PCT"
const GATHER_SPEED_PCT: StringName = &"GATHER_SPEED_PCT"
const BONUS_GATHER_PROC: StringName = &"BONUS_GATHER_PROC"

## Shown as percentages in item tooltips (all other keys are flat numbers).
const PERCENT_KEYS: Array[StringName] = [CRIT_CHANCE, CRIT_DMG, HASTE, ATTACK_SPEED, PHYSICAL_DMG_PCT, MAGICAL_DMG_PCT,
	DAMAGE_REDUCTION, ARMOR_PCT, MAGIC_RES_PCT, RESOURCE_GEN, MAX_HP_PCT, MOVE_SPEED, BOSS_DMG, FIRST_STRIKE_DMG, COOLDOWN_REDUCTION, AOE_RADIUS,
	EXP_GAIN, GOLD_FIND, JUMP_HEIGHT, GATHER_YIELD_PCT, GATHER_SPEED_PCT, BONUS_GATHER_PROC, DROP_RATE,
	STR_PCT, DEX_PCT, INT_PCT, WIS_PCT, VIT_PCT, LIFE_ON_HIT_PCT]

## Keys that stack multiplicatively across sources: 1 - (1 - a) * (1 - b).
const MULTIPLICATIVE: Array[StringName] = [HASTE, COOLDOWN_REDUCTION, DAMAGE_REDUCTION, ARMOR_PCT, MAGIC_RES_PCT]

# Damage types
const PHYSICAL: StringName = &"PHYSICAL"
const MAGICAL: StringName = &"MAGICAL"


static func is_percent(stat_id: StringName) -> bool:
	return PERCENT_KEYS.has(stat_id)


## "+12% Crit Chance" / "+8 STR" style text for tooltips.
static func format_bonus(stat_id: StringName, value: float) -> String:
	var label: String = String(stat_id).replace("_PCT", "").replace("_", " ").capitalize()
	if String(stat_id).length() <= 3:
		label = String(stat_id)
	if is_percent(stat_id):
		return "%+.1f%% %s" % [value * 100.0, label]
	return "%+d %s" % [roundi(value), label]
