class_name MaterialStorage
extends RefCounted
## Account Material Storage Bank: unlimited stacks of every MATERIAL (never gear or potions),
## always displayed in the fixed Category -> Tier order (docs/data_ids.md §1).
## Filled by "Deposit All Materials".

signal changed

var counts: Dictionary[StringName, int] = {}


func get_count(material_id: StringName) -> int:
	return counts.get(material_id, 0)


## Refuses ids that are not registered materials (returns false).
func add(material_id: StringName, amount: int) -> bool:
	if amount <= 0:
		return true
	if not ItemCatalog.is_material(material_id):
		return false
	counts[material_id] = get_count(material_id) + amount
	changed.emit()
	return true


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


## Stored material ids in the fixed Category -> Tier -> id order.
func get_sorted_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for material: MaterialDef in ItemCatalog.get_all_materials():
		if counts.has(material.id):
			ids.append(material.id)
	return ids


func to_dict() -> Dictionary:
	return {"counts": SerializationUtil.count_map_to_dict(counts)}


static func from_dict(data: Dictionary) -> MaterialStorage:
	var storage: MaterialStorage = MaterialStorage.new()
	var loaded: Dictionary[StringName, int] = SerializationUtil.get_count_map(data, "counts")
	for material_id: StringName in loaded:
		if ItemCatalog.is_material(material_id):
			storage.counts[material_id] = loaded[material_id]
	return storage
