class_name ItemBag
extends RefCounted
## Item bag (one per character, plus the 96-slot Account Bank): picked-up gear and stacks (materials, potions) land here
## first so players see what they earned. Each gear piece and each distinct stack
## uses one of `capacity` slots; adding to an existing stack never needs room.

signal changed

const DEFAULT_CAPACITY: int = 48
const BANK_CAPACITY: int = 96


static func create(new_capacity: int) -> ItemBag:
	var bag: ItemBag = ItemBag.new()
	bag.capacity = new_capacity
	return bag


var capacity: int = DEFAULT_CAPACITY
var gear: Array[ItemInstance] = []
var stacks: Dictionary[StringName, int] = {}


func get_used_slots() -> int:
	return gear.size() + stacks.size()


func get_free_slots() -> int:
	return capacity - get_used_slots()


func add_item(item: ItemInstance) -> bool:
	if get_free_slots() <= 0:
		return false
	gear.append(item)
	changed.emit()
	return true


func find_item(uuid: String) -> ItemInstance:
	for item: ItemInstance in gear:
		if item.uuid == uuid:
			return item
	return null


func remove_item(uuid: String) -> ItemInstance:
	for i: int in gear.size():
		if gear[i].uuid == uuid:
			var item: ItemInstance = gear[i]
			gear.remove_at(i)
			changed.emit()
			return item
	return null


func can_add_stack(stack_id: StringName) -> bool:
	return stacks.has(stack_id) or get_free_slots() > 0


func add_stack(stack_id: StringName, amount: int) -> bool:
	if amount <= 0:
		return true
	if not can_add_stack(stack_id):
		return false
	stacks[stack_id] = stacks.get(stack_id, 0) + amount
	changed.emit()
	return true


func get_stack_count(stack_id: StringName) -> int:
	return stacks.get(stack_id, 0)


## Removes up to `amount`; returns how many were removed.
func remove_stack(stack_id: StringName, amount: int) -> int:
	var have: int = get_stack_count(stack_id)
	var taken: int = mini(have, amount)
	if taken <= 0:
		return 0
	if have - taken <= 0:
		stacks.erase(stack_id)
	else:
		stacks[stack_id] = have - taken
	changed.emit()
	return taken


func to_dict() -> Dictionary:
	var gear_data: Array[Dictionary] = []
	for item: ItemInstance in gear:
		gear_data.append(item.to_dict())
	return {"capacity": capacity, "gear": gear_data, "stacks": SerializationUtil.count_map_to_dict(stacks)}


static func from_dict(data: Dictionary) -> ItemBag:
	var bag: ItemBag = ItemBag.new()
	bag.capacity = maxi(1, SerializationUtil.get_int(data, "capacity", DEFAULT_CAPACITY))
	for entry: Variant in SerializationUtil.get_array(data, "gear"):
		if entry is Dictionary:
			var item_data: Dictionary = entry
			bag.gear.append(ItemInstance.from_dict(item_data))
	bag.stacks = SerializationUtil.get_count_map(data, "stacks")
	return bag
