class_name AccountData
extends RefCounted
## Account-bound economy state (100% account-bound: shared by every character):
## gold, the Shared Account Bag, the Material Storage Bank, unlocked Boss
## Crafting Augments and the salvage refund rate. Owned by the AccountManager
## autoload; explicit to_dict()/from_dict() for SaveManager (Phase 4A).

signal changed

const SCHEMA_VERSION: int = 1
## Salvage refunds floor(invested * rate); future Enchanting raises it toward 1.0.
const BASE_SALVAGE_REFUND_RATE: float = 0.75

var gold: int = 0
var bag: SharedBag = SharedBag.new()
var storage: MaterialStorage = MaterialStorage.new()
var augments: Array[StringName] = []
var salvage_refund_rate: float = BASE_SALVAGE_REFUND_RATE


func _init() -> void:
	_connect_children()


# --- Gold ------------------------------------------------------------------------

func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	changed.emit()


func spend_gold(amount: int) -> bool:
	if amount > gold:
		return false
	gold -= amount
	changed.emit()
	return true


# --- Materials -------------------------------------------------------------------

## Owned anywhere (Storage Bank + Shared Bag).
func get_material_count(material_id: StringName) -> int:
	return storage.get_count(material_id) + bag.get_stack_count(material_id)


func has_materials(cost: Dictionary[StringName, int]) -> bool:
	for material_id: StringName in cost:
		if get_material_count(material_id) < cost[material_id]:
			return false
	return true


## Spends from the Storage Bank first, then the bag. All or nothing.
func consume_materials(cost: Dictionary[StringName, int]) -> bool:
	if not has_materials(cost):
		return false
	for material_id: StringName in cost:
		var left: int = cost[material_id] - storage.remove(material_id, cost[material_id])
		if left > 0:
			bag.remove_stack(material_id, left)
	return true


## 1-click "Deposit All Materials": every material stack in the bag moves into
## the categorized Storage Bank (potions and gear stay). Returns stacks moved.
func deposit_all_materials() -> int:
	var moved: int = 0
	for stack_id: StringName in bag.stacks.keys():
		if not ItemCatalog.is_material(stack_id):
			continue
		storage.add(stack_id, bag.remove_stack(stack_id, bag.get_stack_count(stack_id)))
		moved += 1
	return moved


# --- Augments ----------------------------------------------------------------------

func has_augment(augment_id: StringName) -> bool:
	return augments.has(augment_id)


func unlock_augment(augment_id: StringName) -> void:
	if not augments.has(augment_id):
		augments.append(augment_id)
		changed.emit()


func lock_augment(augment_id: StringName) -> void:
	if augments.has(augment_id):
		augments.erase(augment_id)
		changed.emit()


# --- Serialization ---------------------------------------------------------------

func to_dict() -> Dictionary:
	var augment_names: Array[String] = []
	for augment_id: StringName in augments:
		augment_names.append(String(augment_id))
	return {
		"schema_version": SCHEMA_VERSION,
		"gold": gold,
		"bag": bag.to_dict(),
		"storage": storage.to_dict(),
		"augments": augment_names,
		"salvage_refund_rate": salvage_refund_rate,
	}


static func from_dict(data: Dictionary) -> AccountData:
	var account: AccountData = AccountData.new()
	account.gold = maxi(0, SerializationUtil.get_int(data, "gold", 0))
	account.bag = SharedBag.from_dict(SerializationUtil.get_dict(data, "bag"))
	account.storage = MaterialStorage.from_dict(SerializationUtil.get_dict(data, "storage"))
	for entry: Variant in SerializationUtil.get_array(data, "augments"):
		account.augments.append(StringName(str(entry)))
	account.salvage_refund_rate = clampf(SerializationUtil.get_float(data, "salvage_refund_rate", BASE_SALVAGE_REFUND_RATE), BASE_SALVAGE_REFUND_RATE, 1.0)
	account._connect_children()
	return account


func _connect_children() -> void:
	if not bag.changed.is_connected(changed.emit):
		bag.changed.connect(changed.emit)
	if not storage.changed.is_connected(changed.emit):
		storage.changed.connect(changed.emit)
