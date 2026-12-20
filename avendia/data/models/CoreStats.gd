class_name CoreStats
extends RefCounted
## The 5 universal core stats. Mutable runtime model with explicit JSON serialization.

var strength: int = 0
var dexterity: int = 0
var intelligence: int = 0
var wisdom: int = 0
var vitality: int = 0


static func from_starting(values: Dictionary[StringName, int]) -> CoreStats:
	var stats: CoreStats = CoreStats.new()
	stats.strength = values.get(StatIds.STR, 0)
	stats.dexterity = values.get(StatIds.DEX, 0)
	stats.intelligence = values.get(StatIds.INT, 0)
	stats.wisdom = values.get(StatIds.WIS, 0)
	stats.vitality = values.get(StatIds.VIT, 0)
	return stats


func get_value(stat_id: StringName) -> int:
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


## Adds `amount` to one of the five core stats (STR/DEX/INT/WIS/VIT). False for any other id.
func add_points(stat_id: StringName, amount: int = 1) -> bool:
	match stat_id:
		StatIds.STR:
			strength += amount
		StatIds.DEX:
			dexterity += amount
		StatIds.INT:
			intelligence += amount
		StatIds.WIS:
			wisdom += amount
		StatIds.VIT:
			vitality += amount
		_:
			return false
	return true


func duplicate_stats() -> CoreStats:
	return CoreStats.from_dict(to_dict())


func to_dict() -> Dictionary:
	return {
		"STR": strength,
		"DEX": dexterity,
		"INT": intelligence,
		"WIS": wisdom,
		"VIT": vitality,
	}


static func from_dict(data: Dictionary) -> CoreStats:
	var stats: CoreStats = CoreStats.new()
	stats.strength = SerializationUtil.get_int(data, "STR", 0)
	stats.dexterity = SerializationUtil.get_int(data, "DEX", 0)
	stats.intelligence = SerializationUtil.get_int(data, "INT", 0)
	stats.wisdom = SerializationUtil.get_int(data, "WIS", 0)
	stats.vitality = SerializationUtil.get_int(data, "VIT", 0)
	return stats
