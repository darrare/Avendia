class_name StatModifiers
extends RefCounted
## Aggregates stat bonuses from many sources (buffs, passives, gear).
## Additive keys sum; StatIds.MULTIPLICATIVE keys combine as 1 - (1 - a) * (1 - b).

var _values: Dictionary[StringName, float] = {}


func add(stat_id: StringName, value: float) -> void:
	var current: float = _values.get(stat_id, 0.0)
	if StatIds.MULTIPLICATIVE.has(stat_id):
		# Same rule as CombatCalculator.combine_multiplicative(); inlined so this model
		# does not depend on the autoload (which depends on it).
		_values[stat_id] = 1.0 - (1.0 - clampf(current, 0.0, 1.0)) * (1.0 - clampf(value, 0.0, 1.0))
	else:
		_values[stat_id] = current + value


func add_all(values: Dictionary[StringName, float], scale: float = 1.0) -> void:
	for stat_id: StringName in values:
		add(stat_id, values[stat_id] * scale)


func get_value(stat_id: StringName) -> float:
	return _values.get(stat_id, 0.0)
