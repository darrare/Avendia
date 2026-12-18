class_name MaterialStorage
extends RefCounted
## Guild Wars 2-style Account Material Storage Bank: unlimited stacks of every
## material, shown grouped by MaterialDef.category. Filled by "Deposit All".

signal changed

var counts: Dictionary[StringName, int] = {}


func get_count(material_id: StringName) -> int:
	return counts.get(material_id, 0)


func add(material_id: StringName, amount: int) -> void:
	if amount <= 0:
		return
	counts[material_id] = get_count(material_id) + amount
	changed.emit()


func remove(material_id: StringName, amount: int) -> int:
	var have: int = get_count(material_id)
	var taken: int = mini(have, amount)
	if taken <= 0:
		return 0
	if have - taken <= 0:
		counts.erase(material_id)
	else:
		counts[material_id] = have - taken
	changed.emit()
	return taken


func to_dict() -> Dictionary:
	return {"counts": SerializationUtil.count_map_to_dict(counts)}


static func from_dict(data: Dictionary) -> MaterialStorage:
	var storage: MaterialStorage = MaterialStorage.new()
	storage.counts = SerializationUtil.get_count_map(data, "counts")
	return storage
