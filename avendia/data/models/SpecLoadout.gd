class_name SpecLoadout
extends RefCounted
## One saved skill-tree build (node_id -> rank). A character owns
## CharacterData.SPEC_LOADOUT_SLOTS of these; each spends the character's full
## skill-point budget independently, and the active one is what applies in combat.

var display_name: String = ""
var ranks: Dictionary[StringName, int] = {}


static func create(new_name: String) -> SpecLoadout:
	var loadout: SpecLoadout = SpecLoadout.new()
	loadout.display_name = new_name
	return loadout


func get_rank(node_id: StringName) -> int:
	return ranks.get(node_id, 0)


func set_rank(node_id: StringName, rank: int) -> void:
	if rank <= 0:
		ranks.erase(node_id)
	else:
		ranks[node_id] = rank


## Vertical slice: every node rank costs exactly 1 skill point.
func get_spent_points() -> int:
	var total: int = 0
	for node_id: StringName in ranks:
		total += ranks[node_id]
	return total


func clear() -> void:
	ranks.clear()


func to_dict() -> Dictionary:
	var saved_ranks: Dictionary = {}
	for node_id: StringName in ranks:
		saved_ranks[String(node_id)] = ranks[node_id]
	return {"display_name": display_name, "ranks": saved_ranks}


static func from_dict(data: Dictionary) -> SpecLoadout:
	var loadout: SpecLoadout = SpecLoadout.new()
	loadout.display_name = SerializationUtil.get_string(data, "display_name", "")
	loadout.ranks = ranks_from_dict(SerializationUtil.get_dict(data, "ranks"))
	return loadout


static func ranks_from_dict(data: Dictionary) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for key: Variant in data:
		var rank: int = SerializationUtil.get_int(data, str(key), 0)
		if rank > 0:
			result[StringName(str(key))] = rank
	return result
