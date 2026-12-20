class_name AccountData
extends RefCounted
## Account-bound state (shared by every character): the account Bank (gear/potions + gold),
## Material Storage, town stations (Anvil, Crafting Bench, Cauldron), unlocked Boss Augments,
## UnlockFlags, the Orange quest store, Bestiary/boss progress and world-secret cooldowns.
## Key map: docs/data_ids.md §4. Owned by the AccountManager autoload; explicit
## to_dict()/from_dict() for SaveManager. Missing keys fall back to defaults.

signal changed

const SCHEMA_VERSION: int = 4
## loot_filter_max_rarity: -1 = Off, 0 = Common, 1 = Uncommon, 2 = Rare.
const LOOT_FILTER_OFF: int = -1
const LOOT_FILTER_MAX: int = 2
const BOSS_TIER_MAX: int = 10

## Account bank: shared gear/potion slots (reached through the Banker NPC) and shared gold.
var bank: ItemBag = ItemBag.create_bank()
var bank_gold: int = 0
## Set by AccountManager: returns the character being played. `bag` and `gold` below are
## THAT character's own bag and gold (every character has its own).
var active_provider: Callable = Callable()
var _no_character_bag: ItemBag = ItemBag.new()
var _no_character_gold: int = 0
var _no_character_quest_log: QuestLog = QuestLog.new()
var material_storage: MaterialStorage = MaterialStorage.new()
var unlocked_augments: Array[StringName] = []
## Account-wide Orange quests, legacy_skill_points and tutorial tips seen.
var quest_store: QuestProgressStore = QuestProgressStore.new()
## Account-wide UnlockFlags (UnlockFlags.*); a fresh account has none.
var unlock_flags: Array[StringName] = []
var anvil: AnvilData = AnvilData.new()
var crafting_bench: CraftingBenchData = CraftingBenchData.new()
var cauldron: CauldronData = CauldronData.new()
## Field Auto-Salvage: ground drops up to this rarity are salvaged on pickup (-1 = Off).
var loot_filter_max_rarity: int = LOOT_FILTER_OFF
## boss_id -> highest summonable tier (1..10; a boss never listed is tier 1).
var boss_tiers_unlocked: Dictionary[StringName, int] = {}
## boss_id -> highest tier cleared (0..10; 0 / missing = never cleared).
var boss_highest_tiers: Dictionary[StringName, int] = {}
## enemy_id -> total account-wide kills (Bestiary Monolith).
var bestiary_kills: Dictionary[StringName, int] = {}
var monolith_points: int = 0
## world secret id -> UTC unix time when it can next be claimed (GameClock).
var world_secret_cooldowns: Dictionary[StringName, int] = {}
## Skill points granted to EVERY character by Orange skill-point chains (lives in quest_store).
var legacy_skill_points: int:
	get:
		return quest_store.legacy_skill_points
	set(value):
		quest_store.legacy_skill_points = maxi(0, value)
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
	var active: Variant = active_provider.call()
	return active as CharacterData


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
	return material_storage.get_count(material_id) + bag.get_stack_count(material_id)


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
		var left: int = cost[material_id] - material_storage.remove(material_id, cost[material_id])
		if left > 0:
			bag.remove_stack(material_id, left)
	return true


## 1-click "Deposit All Materials": every material stack in the bag moves into
## the categorized Storage Bank (potions, gear and locked slots stay). Returns stacks moved.
func deposit_all_materials() -> int:
	var moved: int = 0
	for stack_id: StringName in bag.stacks.keys():
		if not ItemCatalog.is_material(stack_id) or bag.is_stack_locked(stack_id):
			continue
		material_storage.add(stack_id, bag.remove_stack(stack_id, bag.get_stack_count(stack_id)))
		moved += 1
	return moved


# --- Augments ----------------------------------------------------------------------

func has_augment(augment_id: StringName) -> bool:
	return unlocked_augments.has(augment_id)


func unlock_augment(augment_id: StringName) -> void:
	if not unlocked_augments.has(augment_id):
		unlocked_augments.append(augment_id)
		changed.emit()


func lock_augment(augment_id: StringName) -> void:
	if unlocked_augments.has(augment_id):
		unlocked_augments.erase(augment_id)
		changed.emit()


# --- Unlock flags ------------------------------------------------------------------

func has_flag(flag: StringName) -> bool:
	return flag == &"" or unlock_flags.has(flag)


## Returns true if the flag was new.
func grant_flag(flag: StringName) -> bool:
	if flag == &"" or unlock_flags.has(flag):
		return false
	unlock_flags.append(flag)
	changed.emit()
	return true


# --- Bosses & Bestiary -------------------------------------------------------------

func get_boss_tier_unlocked(boss_id: StringName) -> int:
	var tier: int = boss_tiers_unlocked.get(boss_id, 1)
	return clampi(tier, 1, BOSS_TIER_MAX)


func get_boss_highest_tier(boss_id: StringName) -> int:
	var tier: int = boss_highest_tiers.get(boss_id, 0)
	return clampi(tier, 0, BOSS_TIER_MAX)


func add_bestiary_kills(enemy_id: StringName, amount: int) -> void:
	if amount > 0:
		bestiary_kills[enemy_id] = bestiary_kills.get(enemy_id, 0) + amount


## The per-character Quest Log (Yellow/Blue, tracker pins) of the active character.
var active_quest_log: QuestLog:
	get:
		var character: CharacterData = _active()
		return character.quest_log if character != null else _no_character_quest_log


# --- Serialization ---------------------------------------------------------------

func to_dict() -> Dictionary:
	var augment_names: Array[String] = []
	for augment_id: StringName in unlocked_augments:
		augment_names.append(String(augment_id))
	var flag_names: Array[String] = []
	for flag: StringName in unlock_flags:
		flag_names.append(String(flag))
	return {
		"schema_version": SCHEMA_VERSION,
		"bank": bank.to_dict(),
		"bank_gold": bank_gold,
		"material_storage": material_storage.to_dict(),
		"anvil": anvil.to_dict(),
		"crafting_bench": crafting_bench.to_dict(),
		"cauldron": cauldron.to_dict(),
		"unlocked_augments": augment_names,
		"loot_filter_max_rarity": loot_filter_max_rarity,
		"boss_tiers_unlocked": SerializationUtil.count_map_to_dict(boss_tiers_unlocked),
		"boss_highest_tiers": SerializationUtil.count_map_to_dict(boss_highest_tiers),
		"quest_store": quest_store.to_dict(),
		"unlock_flags": flag_names,
		"bestiary_kills": SerializationUtil.count_map_to_dict(bestiary_kills),
		"monolith_points": monolith_points,
		"world_secret_cooldowns": SerializationUtil.count_map_to_dict(world_secret_cooldowns),
		"last_verified_utc": last_verified_utc,
		"offline_cap_seconds": offline_cap_seconds,
	}


static func from_dict(data: Dictionary) -> AccountData:
	var account: AccountData = AccountData.new()
	account.bank_gold = maxi(0, SerializationUtil.get_int(data, "bank_gold", 0))
	account.bank = ItemBag.from_dict(SerializationUtil.get_dict(data, "bank"))
	account.bank.configure_as_bank()
	account.material_storage = MaterialStorage.from_dict(SerializationUtil.get_dict(data, "material_storage"))
	account.anvil = AnvilData.from_dict(SerializationUtil.get_dict(data, "anvil"))
	account.crafting_bench = CraftingBenchData.from_dict(SerializationUtil.get_dict(data, "crafting_bench"))
	account.cauldron = CauldronData.from_dict(SerializationUtil.get_dict(data, "cauldron"))
	for entry: Variant in SerializationUtil.get_array(data, "unlocked_augments"):
		account.unlocked_augments.append(StringName(str(entry)))
	account.loot_filter_max_rarity = clampi(SerializationUtil.get_int(data, "loot_filter_max_rarity", LOOT_FILTER_OFF), LOOT_FILTER_OFF, LOOT_FILTER_MAX)
	account.boss_tiers_unlocked = SerializationUtil.get_count_map(data, "boss_tiers_unlocked")
	account.boss_highest_tiers = SerializationUtil.get_count_map(data, "boss_highest_tiers")
	account.quest_store = QuestProgressStore.from_dict(SerializationUtil.get_dict(data, "quest_store"))
	for entry: Variant in SerializationUtil.get_array(data, "unlock_flags"):
		var flag: StringName = StringName(str(entry))
		if not account.unlock_flags.has(flag):
			account.unlock_flags.append(flag)
	account.bestiary_kills = SerializationUtil.get_count_map(data, "bestiary_kills")
	account.monolith_points = maxi(0, SerializationUtil.get_int(data, "monolith_points", 0))
	account.world_secret_cooldowns = SerializationUtil.get_count_map(data, "world_secret_cooldowns")
	account.last_verified_utc = maxi(0, SerializationUtil.get_int(data, "last_verified_utc", 0))
	account.offline_cap_seconds = clampi(SerializationUtil.get_int(data, "offline_cap_seconds", EfficiencyRates.BASE_OFFLINE_CAP_SECONDS),
			EfficiencyRates.BASE_OFFLINE_CAP_SECONDS, EfficiencyRates.MAX_OFFLINE_CAP_SECONDS)
	account._connect_children()
	return account


func _connect_children() -> void:
	if not bank.changed.is_connected(changed.emit):
		bank.changed.connect(changed.emit)
	if not material_storage.changed.is_connected(changed.emit):
		material_storage.changed.connect(changed.emit)
