class_name AccountData
extends RefCounted
## Account-bound economy state (100% account-bound: shared by every character):
## the account Bank (gear/potions + gold), the Material Storage Bank, unlocked Boss
## Crafting Augments and the salvage refund rate. Owned by the AccountManager
## autoload; explicit to_dict()/from_dict() for SaveManager (Phase 4A).

signal changed

const SCHEMA_VERSION: int = 3
## Salvage refunds floor(invested * rate); future Enchanting raises it toward 1.0.
const BASE_SALVAGE_REFUND_RATE: float = 0.75

## Account bank: shared gear/potion slots (reached through the Banker NPC) and shared gold.
var bank: ItemBag = ItemBag.create(ItemBag.BANK_CAPACITY)
var bank_gold: int = 0
## Set by AccountManager: returns the character being played. `bag` and `gold` below are
## THAT character's own bag and gold (every character has its own).
var active_provider: Callable = Callable()
var _no_character_bag: ItemBag = ItemBag.new()
var _no_character_gold: int = 0
var storage: MaterialStorage = MaterialStorage.new()
var augments: Array[StringName] = []
## Account-wide Orange quest chain, unlock flags and Blue kill banks (Phase 5A).
var quests: QuestLog = QuestLog.new()
## Greenhollow Brewing Cauldrons (tier, bays, queues).
var cauldron: CauldronData = CauldronData.new()
var salvage_refund_rate: float = BASE_SALVAGE_REFUND_RATE
## Skill points granted to EVERY character by finished Teal quest chains.
var legacy_skill_points: int = 0
## Offline clock high-water mark (Unix UTC seconds): the latest real time ever
## seen. GameClock clamps offline gains against it so rolling the system clock
## back cannot create or repeat gains.
var last_verified_utc: int = 0
## Longest offline stretch banked per character: 24h now, up to 7 days via
## future account upgrades (EfficiencyRates.MAX_OFFLINE_CAP_SECONDS).
var offline_cap_seconds: int = EfficiencyRates.BASE_OFFLINE_CAP_SECONDS


func _init() -> void:
	_connect_children()


# --- Gold ------------------------------------------------------------------------

## The active character's bag (see active_provider).
var bag: ItemBag:
	get:
		var character: CharacterData = _active()
		if character == null:
			return _no_character_bag
		if not character.bag.changed.is_connected(changed.emit):
			character.bag.changed.connect(changed.emit)
		return character.bag


## The active character's gold.
var gold: int:
	get:
		var character: CharacterData = _active()
		return character.gold if character != null else _no_character_gold
	set(value):
		var character: CharacterData = _active()
		if character != null:
			character.gold = maxi(0, value)
		else:
			_no_character_gold = maxi(0, value)


func _active() -> CharacterData:
	if not active_provider.is_valid():
		return null
	return active_provider.call() as CharacterData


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

## Owned by the active character (account Storage Bank + its own bag).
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
		"bank": bank.to_dict(),
		"bank_gold": bank_gold,
		"storage": storage.to_dict(),
		"augments": augment_names,
		"quests": quests.to_dict(),
		"cauldron": cauldron.to_dict(),
		"salvage_refund_rate": salvage_refund_rate,
		"legacy_skill_points": legacy_skill_points,
		"last_verified_utc": last_verified_utc,
		"offline_cap_seconds": offline_cap_seconds,
	}


static func from_dict(data: Dictionary) -> AccountData:
	var account: AccountData = AccountData.new()
	account.bank_gold = maxi(0, SerializationUtil.get_int(data, "bank_gold", 0))
	account.bank = ItemBag.from_dict(SerializationUtil.get_dict(data, "bank"))
	account.bank.capacity = maxi(account.bank.capacity, ItemBag.BANK_CAPACITY)
	account.storage = MaterialStorage.from_dict(SerializationUtil.get_dict(data, "storage"))
	for entry: Variant in SerializationUtil.get_array(data, "augments"):
		account.augments.append(StringName(str(entry)))
	account.quests = QuestLog.from_dict(SerializationUtil.get_dict(data, "quests"))
	account.cauldron = CauldronData.from_dict(SerializationUtil.get_dict(data, "cauldron"))
	account.legacy_skill_points = maxi(0, SerializationUtil.get_int(data, "legacy_skill_points", 0))
	account.salvage_refund_rate = clampf(SerializationUtil.get_float(data, "salvage_refund_rate", BASE_SALVAGE_REFUND_RATE), BASE_SALVAGE_REFUND_RATE, 1.0)
	account.last_verified_utc = maxi(0, SerializationUtil.get_int(data, "last_verified_utc", 0))
	account.offline_cap_seconds = clampi(SerializationUtil.get_int(data, "offline_cap_seconds", EfficiencyRates.BASE_OFFLINE_CAP_SECONDS),
			EfficiencyRates.BASE_OFFLINE_CAP_SECONDS, EfficiencyRates.MAX_OFFLINE_CAP_SECONDS)
	account._connect_children()
	return account


func _connect_children() -> void:
	if not bank.changed.is_connected(changed.emit):
		bank.changed.connect(changed.emit)
	if not storage.changed.is_connected(changed.emit):
		storage.changed.connect(changed.emit)
