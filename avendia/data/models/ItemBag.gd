class_name ItemBag
extends RefCounted
## Item container used for the per-character 48-slot bag (50 per stack) and the 96-slot
## Account Bank (unlimited stack size). Gear and stacks (materials, potions) land here.
## Slot layout (what `locked_slots` indexes): gear in order first, then one slot index per
## distinct stack id in insertion order; a stack larger than `stack_limit` occupies
## ceil(count / stack_limit) capacity slots. Sort() never moves a locked slot.
## Spec: docs/GameplayFeatures/bank_and_potions.md.

signal changed

const DEFAULT_CAPACITY: int = 48
const BANK_CAPACITY: int = 96
## Base stack limit of the character bag (fixed for now).
const BAG_STACK_LIMIT: int = 50
## stack_limit value meaning "no limit" (Account Bank).
const UNLIMITED_STACK: int = 0

var capacity: int = DEFAULT_CAPACITY
## Max units per stack slot; UNLIMITED_STACK (0) = one slot per stack id.
var stack_limit: int = BAG_STACK_LIMIT
var gear: Array[ItemInstance] = []
var stacks: Dictionary[StringName, int] = {}
## Slot indices (see class doc) the player locked: Sort and quick-salvage skip them.
var locked_slots: Array[int] = []


static func create(new_capacity: int) -> ItemBag:
	var bag: ItemBag = ItemBag.new()
	bag.capacity = new_capacity
	return bag


static func create_bank() -> ItemBag:
	var bag: ItemBag = ItemBag.create(BANK_CAPACITY)
	bag.stack_limit = UNLIMITED_STACK
	return bag


## Forces the Account Bank invariants (>= 96 slots, unlimited stack size).
func configure_as_bank() -> void:
	capacity = maxi(capacity, BANK_CAPACITY)
	stack_limit = UNLIMITED_STACK


func slots_for_count(count: int) -> int:
	if count <= 0:
		return 0
	if stack_limit <= 0:
		return 1
	return ceili(float(count) / float(stack_limit))


func get_used_slots() -> int:
	var used: int = gear.size()
	for stack_id: StringName in stacks:
		used += slots_for_count(stacks[stack_id])
	return used


func get_free_slots() -> int:
	return capacity - get_used_slots()


# --- Locking ----------------------------------------------------------------------

## Number of lockable slot indices (gear pieces + distinct stacks).
func get_lockable_count() -> int:
	return gear.size() + stacks.size()


func is_slot_locked(slot_index: int) -> bool:
	return locked_slots.has(slot_index)


## Returns the new lock state. Out-of-range indices are ignored (returns false).
func toggle_lock(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= get_lockable_count():
		return false
	if locked_slots.has(slot_index):
		locked_slots.erase(slot_index)
		changed.emit()
		return false
	locked_slots.append(slot_index)
	locked_slots.sort()
	changed.emit()
	return true


func is_item_locked(item: ItemInstance) -> bool:
	var index: int = gear.find(item)
	return index >= 0 and is_slot_locked(index)


func is_stack_locked(stack_id: StringName) -> bool:
	var index: int = _stack_slot_index(stack_id)
	return index >= 0 and is_slot_locked(index)


## Locks / unlocks the slot holding `item`. Returns the new lock state.
func toggle_item_lock(item: ItemInstance) -> bool:
	return toggle_lock(gear.find(item))


## Locks / unlocks the slot holding the `stack_id` stack. Returns the new lock state.
func toggle_stack_lock(stack_id: StringName) -> bool:
	return toggle_lock(_stack_slot_index(stack_id))


func _stack_slot_index(stack_id: StringName) -> int:
	var position: int = stacks.keys().find(stack_id)
	return -1 if position < 0 else gear.size() + position


## A slot index was inserted (+1) or removed (-1) at `at_index`: keep later locks on their items.
func _shift_locks(at_index: int, delta: int) -> void:
	var shifted: Array[int] = []
	for index: int in locked_slots:
		if delta < 0 and index == at_index:
			continue
		shifted.append(index + delta if index >= at_index else index)
	locked_slots = shifted


# --- Gear ---------------------------------------------------------------------------

func add_item(item: ItemInstance) -> bool:
	if get_free_slots() <= 0:
		return false
	_shift_locks(gear.size(), 1)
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
			_shift_locks(i, -1)
			changed.emit()
			return item
	return null


# --- Stacks -------------------------------------------------------------------------

## Extra capacity slots `amount` more units of `stack_id` would need.
func _extra_slots_needed(stack_id: StringName, amount: int) -> int:
	var have: int = stacks.get(stack_id, 0)
	return slots_for_count(have + amount) - slots_for_count(have)


func can_add_stack(stack_id: StringName, amount: int = 1) -> bool:
	return _extra_slots_needed(stack_id, maxi(1, amount)) <= get_free_slots()


## How many of `amount` fit right now (respects the stack limit and free slots).
func get_stack_room(stack_id: StringName, amount: int) -> int:
	if amount <= 0:
		return 0
	if stack_limit <= 0:
		return amount if (stacks.has(stack_id) or get_free_slots() > 0) else 0
	var have: int = stacks.get(stack_id, 0)
	var used_slots: int = slots_for_count(have)
	var spare_in_last: int = used_slots * stack_limit - have
	return mini(amount, spare_in_last + maxi(0, get_free_slots()) * stack_limit)


## All or nothing.
func add_stack(stack_id: StringName, amount: int) -> bool:
	if amount <= 0:
		return true
	if not can_add_stack(stack_id, amount):
		return false
	stacks[stack_id] = stacks.get(stack_id, 0) + amount
	changed.emit()
	return true


## Adds as many as fit; returns how many were added (partial pickup).
func add_stack_partial(stack_id: StringName, amount: int) -> int:
	var fits: int = get_stack_room(stack_id, amount)
	if fits > 0:
		stacks[stack_id] = stacks.get(stack_id, 0) + fits
		changed.emit()
	return fits


func get_stack_count(stack_id: StringName) -> int:
	return stacks.get(stack_id, 0)


## Removes up to `amount`; returns how many were removed.
func remove_stack(stack_id: StringName, amount: int) -> int:
	var have: int = get_stack_count(stack_id)
	var taken: int = mini(have, amount)
	if taken <= 0:
		return 0
	if have - taken <= 0:
		var slot_index: int = _stack_slot_index(stack_id)
		stacks.erase(stack_id)
		_shift_locks(slot_index, -1)
	else:
		stacks[stack_id] = have - taken
	changed.emit()
	return taken


# --- Sort ---------------------------------------------------------------------------

## Deterministic Sort: Category -> Slot/Tier -> Rarity -> ID. Locked slots keep their
## position and contents; everything else is reordered around them.
func sort_unlocked() -> void:
	var movable_gear: Array[ItemInstance] = []
	for i: int in gear.size():
		if not locked_slots.has(i):
			movable_gear.append(gear[i])
	movable_gear.sort_custom(_gear_before)
	var sorted_gear: Array[ItemInstance] = []
	var cursor: int = 0
	for i: int in gear.size():
		if locked_slots.has(i):
			sorted_gear.append(gear[i])
		else:
			sorted_gear.append(movable_gear[cursor])
			cursor += 1
	gear = sorted_gear

	var stack_ids: Array[StringName] = []
	stack_ids.assign(stacks.keys())
	var movable_ids: Array[StringName] = []
	for i: int in stack_ids.size():
		if not locked_slots.has(gear.size() + i):
			movable_ids.append(stack_ids[i])
	movable_ids.sort_custom(_stack_before)
	var sorted_stacks: Dictionary[StringName, int] = {}
	cursor = 0
	for i: int in stack_ids.size():
		var stack_id: StringName = stack_ids[i]
		if not locked_slots.has(gear.size() + i):
			stack_id = movable_ids[cursor]
			cursor += 1
		sorted_stacks[stack_id] = stacks[stack_id]
	stacks = sorted_stacks
	changed.emit()


static func _slot_rank(def: ItemDef) -> int:
	if def == null:
		return 99
	var slots: Array[StringName] = EquipmentSlots.get_slots_for(def.slot_type)
	return EquipmentSlots.ALL.find(slots[0]) if not slots.is_empty() else 99


static func _gear_before(a: ItemInstance, b: ItemInstance) -> bool:
	var def_a: ItemDef = ItemCatalog.get_item(a.def_id)
	var def_b: ItemDef = ItemCatalog.get_item(b.def_id)
	var slot_a: int = _slot_rank(def_a)
	var slot_b: int = _slot_rank(def_b)
	if slot_a != slot_b:
		return slot_a < slot_b
	var tier_a: int = a.zone_tier if a.zone_tier > 0 else (def_a.zone_tier if def_a != null else 0)
	var tier_b: int = b.zone_tier if b.zone_tier > 0 else (def_b.zone_tier if def_b != null else 0)
	if tier_a != tier_b:
		return tier_a < tier_b
	var rarity_a: int = ItemInstance.get_rarity_index(a.rarity)
	var rarity_b: int = ItemInstance.get_rarity_index(b.rarity)
	if rarity_a != rarity_b:
		return rarity_a > rarity_b
	if a.def_id != b.def_id:
		return String(a.def_id) < String(b.def_id)
	return a.uuid < b.uuid


## Materials first (Category -> Tier), then everything else (potions) by id.
static func _stack_before(a: StringName, b: StringName) -> bool:
	var mat_a: MaterialDef = ItemCatalog.get_material(a)
	var mat_b: MaterialDef = ItemCatalog.get_material(b)
	if (mat_a != null) != (mat_b != null):
		return mat_a != null
	if mat_a != null:
		var category_a: int = MaterialDef.get_category_index(mat_a.category)
		var category_b: int = MaterialDef.get_category_index(mat_b.category)
		if category_a != category_b:
			return category_a < category_b
		if mat_a.sort_order != mat_b.sort_order:
			return mat_a.sort_order < mat_b.sort_order
	return String(a) < String(b)


# --- Serialization ----------------------------------------------------------------

func to_dict() -> Dictionary:
	var gear_data: Array[Dictionary] = []
	for item: ItemInstance in gear:
		gear_data.append(item.to_dict())
	return {
		"capacity": capacity,
		"stack_limit": stack_limit,
		"gear": gear_data,
		"stacks": SerializationUtil.count_map_to_dict(stacks),
		"locked_slots": locked_slots.duplicate(),
	}


static func from_dict(data: Dictionary) -> ItemBag:
	var bag: ItemBag = ItemBag.new()
	bag.capacity = maxi(1, SerializationUtil.get_int(data, "capacity", DEFAULT_CAPACITY))
	bag.stack_limit = maxi(UNLIMITED_STACK, SerializationUtil.get_int(data, "stack_limit", BAG_STACK_LIMIT))
	for entry: Variant in SerializationUtil.get_array(data, "gear"):
		if entry is Dictionary:
			var item_data: Dictionary = entry
			bag.gear.append(ItemInstance.from_dict(item_data))
	bag.stacks = SerializationUtil.get_count_map(data, "stacks")
	var lockable: int = bag.get_lockable_count()
	for entry: Variant in SerializationUtil.get_array(data, "locked_slots"):
		if entry is int or entry is float:
			var as_float: float = entry
			var index: int = roundi(as_float)
			if index >= 0 and index < lockable and not bag.locked_slots.has(index):
				bag.locked_slots.append(index)
	bag.locked_slots.sort()
	return bag
