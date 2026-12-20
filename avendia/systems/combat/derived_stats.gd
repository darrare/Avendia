class_name DerivedStats
extends RefCounted
## Final combat/gathering numbers produced by CombatCalculator.compute_derived_stats().
## Fractions: 0.05 = 5%. Multipliers: 1.0 = 100%.

# Effective core stats (after % bonuses)
var strength: int = 0
var dexterity: int = 0
var intelligence: int = 0
var wisdom: int = 0
var vitality: int = 0

var max_hp: int = 1
## Class-neutral ATK base: level-scaled own attack + WEAPON_ATK + flat ATK (before STR / INT).
var base_attack: float = 0.0
## Final Physical / Magical ATK: base ATK + STR / INT, scaled by the % ATK bonuses. Every damage
## source scales off these (never off raw attributes).
var physical_attack: float = 0.0
var magical_attack: float = 0.0
var armor: float = 0.0
var magic_resist: float = 0.0
var damage_reduction: float = 0.0
var attack_speed: float = 0.0
var crit_chance: float = 0.0
var crit_damage: float = 1.5
var haste: float = 0.0
## Cooldown Reduction % - a distinct stat from Haste; both shorten cooldowns (multiplicatively).
var cooldown_reduction: float = 0.0
## Damage bonus vs. targets above 80% HP (fraction; replaces Execute).
var first_strike_dmg: float = 0.0
var resource_regen: float = 0.0
var move_speed_mult: float = 1.0

var gather_yield: float = 0.0
var gather_speed: float = 0.0
## Drop Rate: how OFTEN items / rare materials drop (INT + gear + potions + Monolith).
var drop_rate: float = 0.0
## Drop Rarity score R: drives loot rarity weights (gear / potions / Monolith / bosses; never INT).
var drop_rarity: float = 0.0
var bonus_gather_proc: float = 0.0
## Effective damage per second of one 100%-coefficient basic attack per second: best ATK x
## attack speed x expected crit. Class-neutral, so fast low-damage
## and slow heavy hitters rate the same. Drives Multi-Kill (OverkillRules).
var power_rating: float = 0.0


## Effective (after % bonuses) value of one core stat.
func get_core_value(stat_id: StringName) -> int:
	match stat_id:
		StatIds.STR:
			return strength
		StatIds.DEX:
			return dexterity
		StatIds.INT:
			return intelligence
		StatIds.WIS:
			return wisdom
		StatIds.VIT:
			return vitality
	return 0


## ATK that scales a hit of this damage type.
func get_attack(damage_type: StringName) -> float:
	return magical_attack if damage_type == StatIds.MAGICAL else physical_attack


func get_mitigation(damage_type: StringName) -> float:
	return magic_resist if damage_type == StatIds.MAGICAL else armor
