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
var base_attack: float = 0.0
var physical_damage_mult: float = 1.0
var magical_damage_mult: float = 1.0
var armor: float = 0.0
var magic_resist: float = 0.0
var damage_reduction: float = 0.0
var attack_speed: float = 0.0
var crit_chance: float = 0.0
var crit_damage: float = 1.5
var haste: float = 0.0
var resource_regen: float = 0.0
var move_speed_mult: float = 1.0

var gather_yield: float = 0.0
var gather_speed: float = 0.0
var rare_drop_chance: float = 0.0
var bonus_gather_proc: float = 0.0
## Effective damage per second of one 100%-coefficient basic attack per second: base attack x
## best damage multiplier x attack speed x expected crit. Class-neutral, so fast low-damage
## and slow heavy hitters rate the same. Drives Multi-Kill (OverkillRules).
var power_rating: float = 0.0


func get_damage_mult(damage_type: StringName) -> float:
	return magical_damage_mult if damage_type == StatIds.MAGICAL else physical_damage_mult


func get_mitigation(damage_type: StringName) -> float:
	return magic_resist if damage_type == StatIds.MAGICAL else armor
