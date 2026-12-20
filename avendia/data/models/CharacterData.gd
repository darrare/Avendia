class_name CharacterData
extends RefCounted
## Persistent per-character state (one roster slot). Mutable runtime model with
## explicit to_dict()/from_dict() so SaveManager (Phase 4A) can write save_data.json.

## v2: skill ranks moved into spec_loadouts; unspent points are derived.
## v3: equipment (10-slot paper doll) and the Auto-Potion Belt.
## v4: Auto Mode settings and the per-character offline clock (last_active_utc).
## v5 (Phase 1): quest_log, map_kill_counts, last_activity_focus, heal slot, auto_workflow.
const SCHEMA_VERSION: int = 6
## Free Spec Loadout Slots every character gets (MASTER_SPEC §3).
const SPEC_LOADOUT_SLOTS: int = 2
## Auto-Potion Belt: 2 free slots, the 3rd is unlockable.
const BELT_SLOTS_FREE: int = 2
const BELT_SLOTS_MAX: int = 3

var character_id: String = ""
var display_name: String = ""
var class_id: StringName = &""
var level: int = 1
var experience: int = 0
var core_stats: CoreStats = CoreStats.new()
## Core Stat Points already allocated into STR/DEX/INT/WIS/VIT (+3 are earned per level).
var core_points_spent: int = 0
## Skill points from sources other than levelling (Zone 1 Yellow Side Quests).
var bonus_skill_points: int = 0
var spec_loadouts: Array[SpecLoadout] = []
var active_loadout_index: int = 0
## Current class resource (Rage/Mana), persisted so swapping characters keeps it.
var current_resource: float = 0.0
## Equipped gear by EquipmentSlots id (missing key = empty slot).
var equipment: Dictionary[StringName, ItemInstance] = {}
## Always BELT_SLOTS_MAX entries; only the first belt_slots_unlocked are usable.
var potion_belt: Array[PotionBeltSlot] = []
var belt_slots_unlocked: int = BELT_SLOTS_FREE
## Dedicated HEAL slot (flat-HP Healing Draughts, `H` key): potion id + stack count.
var heal_slot_id: StringName = &""
var heal_slot_count: int = 0
## The HEAL slot drinks when HP falls below this fraction of Max HP.
const DEFAULT_AUTO_HEAL_THRESHOLD: float = 0.40
var auto_heal_threshold: float = DEFAULT_AUTO_HEAL_THRESHOLD
## Runtime only: Auto Mode is NEVER persisted and always starts OFF (login / character switch).
var auto_enabled: bool = false
## This character's own bag and gold (items move between characters through the Account Bank).
var bag: ItemBag = ItemBag.new()
var gold: int = 0
## The character's last MANUAL activity: decides what it does while Auto and while offline:
## monster hunting (COMBAT) or endless harvesting (GATHER). Set by AutoController.record_activity().
var last_activity_focus: StringName = AutoWorkflow.FOCUS_COMBAT
## GatherTable node id harvested in Gather Mode ("" = nearest / default node).
var gather_node_id: StringName = &""
## Player-authored Auto Workflow rules; null falls back to the class preset for the focus.
var auto_workflow: AutoWorkflow = null
## Unix UTC seconds of the last moment this character was the one being played
## (or last collected offline gains). Offline time banks from here (GameClock).
## 0 = never stamped (new character): no offline time.
var last_active_utc: int = 0
## Highest real UTC time ever seen for this character; offline gains clamp against it so
## rolling the system clock back cannot create or repeat gains.
var last_verified_utc: int = 0
## Zone 1 progression (Phase 5A). Each character remembers its own map and must
## clear every map itself (kills per map) before the next opens for it.
var map_id: StringName = MapCatalog.TOWN_ID
## Maps this character has entered (Greenhollow Village must be seen before Dewcap Glade).
var visited_maps: Array[StringName] = []
## Runtime copy of AccountData.legacy_skill_points (Teal quest rewards), set by AccountManager.
var account_skill_points: int = 0
## Per-character gate progress: map id -> monsters defeated there.
var map_kill_counts: Dictionary[StringName, int] = {}
## Yellow / Blue quests and this character's tracker pins (Orange quests are account-wide).
var quest_log: QuestLog = QuestLog.new()


func _init() -> void:
	_ensure_loadouts()
	_ensure_belt()


func get_equipped(slot: StringName) -> ItemInstance:
	return equipment.get(slot, null)


static func create_new(new_id: String, new_name: String, class_def: ClassJobDef) -> CharacterData:
	var character: CharacterData = CharacterData.new()
	character.character_id = new_id
	character.display_name = new_name
	character.class_id = class_def.id
	character.core_stats = CoreStats.from_starting(class_def.starting_core_stats)
	character.current_resource = class_def.starting_resource
	return character


## +3 Core Stat Points per level after the first (CombatCalculator.CORE_POINTS_PER_LEVEL).
func get_total_core_points() -> int:
	return maxi(0, level - 1) * CombatCalculator.CORE_POINTS_PER_LEVEL


func get_unspent_core_points() -> int:
	return maxi(0, get_total_core_points() - core_points_spent)


## Spends one Core Stat Point on STR / DEX / INT / WIS / VIT (secondary stats are never allocatable).
func allocate_core_point(stat_id: StringName) -> bool:
	if get_unspent_core_points() <= 0 or not StatIds.CORE.has(stat_id):
		return false
	core_stats.add_points(stat_id)
	core_points_spent += 1
	return true


## 1 skill point per level after the first, plus bonus (quest) points.
func get_total_skill_points() -> int:
	return maxi(0, level - 1) + bonus_skill_points + account_skill_points


func get_active_loadout() -> SpecLoadout:
	return spec_loadouts[active_loadout_index]


func get_unspent_skill_points(loadout: SpecLoadout = null) -> int:
	var target: SpecLoadout = loadout if loadout != null else get_active_loadout()
	return get_total_skill_points() - target.get_spent_points()


func to_dict() -> Dictionary:
	var loadouts: Array[Dictionary] = []
	for loadout: SpecLoadout in spec_loadouts:
		loadouts.append(loadout.to_dict())
	return {
		"schema_version": SCHEMA_VERSION,
		"character_id": character_id,
		"display_name": display_name,
		"class_id": String(class_id),
		"level": level,
		"experience": experience,
		"core_stats": core_stats.to_dict(),
		"core_points_spent": core_points_spent,
		"bonus_skill_points": bonus_skill_points,
		"spec_loadouts": loadouts,
		"active_loadout_index": active_loadout_index,
		"current_resource": current_resource,
		"equipment": _equipment_to_dict(),
		"potion_belt": _belt_to_array(),
		"belt_slots_unlocked": belt_slots_unlocked,
		"heal_slot_id": String(heal_slot_id),
		"heal_slot_count": heal_slot_count,
		"auto_heal_threshold": auto_heal_threshold,
		"bag": bag.to_dict(),
		"gold": gold,
		"last_activity_focus": String(last_activity_focus),
		"auto_workflow": auto_workflow.to_dict() if auto_workflow != null else {},
		"gather_node_id": String(gather_node_id),
		"last_active_utc": last_active_utc,
		"last_verified_utc": last_verified_utc,
		"map_id": String(map_id),
		"visited_maps": _visited_to_array(),
		"map_kill_counts": SerializationUtil.count_map_to_dict(map_kill_counts),
		"quest_log": quest_log.to_dict(),
	}


func _equipment_to_dict() -> Dictionary:
	var out: Dictionary = {}
	for slot: StringName in equipment:
		out[String(slot)] = equipment[slot].to_dict()
	return out


func _visited_to_array() -> Array[String]:
	var names: Array[String] = []
	for visited: StringName in visited_maps:
		names.append(String(visited))
	return names


func _belt_to_array() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot: PotionBeltSlot in potion_belt:
		out.append(slot.to_dict())
	return out


static func from_dict(data: Dictionary) -> CharacterData:
	var character: CharacterData = CharacterData.new()
	character.character_id = SerializationUtil.get_string(data, "character_id", "")
	character.display_name = SerializationUtil.get_string(data, "display_name", "")
	character.class_id = StringName(SerializationUtil.get_string(data, "class_id", ""))
	character.level = maxi(1, SerializationUtil.get_int(data, "level", 1))
	character.experience = maxi(0, SerializationUtil.get_int(data, "experience", 0))
	character.core_stats = CoreStats.from_dict(SerializationUtil.get_dict(data, "core_stats"))
	character.core_points_spent = maxi(0, SerializationUtil.get_int(data, "core_points_spent", 0))
	character.bonus_skill_points = maxi(0, SerializationUtil.get_int(data, "bonus_skill_points", 0))
	character.current_resource = SerializationUtil.get_float(data, "current_resource", 0.0)

	character.spec_loadouts.clear()
	var saved: Variant = data.get("spec_loadouts", null)
	if saved is Array:
		var saved_loadouts: Array = saved
		for entry: Variant in saved_loadouts:
			if entry is Dictionary and character.spec_loadouts.size() < SPEC_LOADOUT_SLOTS:
				var entry_dict: Dictionary = entry
				character.spec_loadouts.append(SpecLoadout.from_dict(entry_dict))
	elif data.has("skill_ranks"):
		# v1 migration: the single rank map becomes Spec 1.
		var migrated: SpecLoadout = SpecLoadout.create(_default_loadout_name(0))
		migrated.ranks = SpecLoadout.ranks_from_dict(SerializationUtil.get_dict(data, "skill_ranks"))
		character.spec_loadouts.append(migrated)
	character._ensure_loadouts()
	character.active_loadout_index = clampi(SerializationUtil.get_int(data, "active_loadout_index", 0), 0, SPEC_LOADOUT_SLOTS - 1)

	var saved_equipment: Dictionary = SerializationUtil.get_dict(data, "equipment")
	for key: Variant in saved_equipment:
		var item_data: Variant = saved_equipment[key]
		if item_data is Dictionary and EquipmentSlots.ALL.has(StringName(str(key))):
			var item_dict: Dictionary = item_data
			character.equipment[StringName(str(key))] = ItemInstance.from_dict(item_dict)
	character.potion_belt.clear()
	for entry: Variant in SerializationUtil.get_array(data, "potion_belt"):
		if entry is Dictionary and character.potion_belt.size() < BELT_SLOTS_MAX:
			var slot_dict: Dictionary = entry
			character.potion_belt.append(PotionBeltSlot.from_dict(slot_dict))
	character._ensure_belt()
	character.belt_slots_unlocked = clampi(SerializationUtil.get_int(data, "belt_slots_unlocked", BELT_SLOTS_FREE), BELT_SLOTS_FREE, BELT_SLOTS_MAX)

	character.auto_heal_threshold = clampf(SerializationUtil.get_float(data, "auto_heal_threshold", DEFAULT_AUTO_HEAL_THRESHOLD), 0.1, 0.9)
	character.heal_slot_id = StringName(SerializationUtil.get_string(data, "heal_slot_id", ""))
	character.heal_slot_count = maxi(0, SerializationUtil.get_int(data, "heal_slot_count", 0))
	if character.heal_slot_id == &"":
		character.heal_slot_count = 0
	character.bag = ItemBag.from_dict(SerializationUtil.get_dict(data, "bag"))
	character.gold = maxi(0, SerializationUtil.get_int(data, "gold", 0))
	var saved_focus: StringName = StringName(SerializationUtil.get_string(data, "last_activity_focus", "COMBAT"))
	character.last_activity_focus = saved_focus if saved_focus == AutoWorkflow.FOCUS_GATHER else AutoWorkflow.FOCUS_COMBAT
	var saved_node: StringName = StringName(SerializationUtil.get_string(data, "gather_node_id", ""))
	character.gather_node_id = saved_node if GatherTable.is_valid(saved_node) else &""
	character.auto_workflow = _workflow_from(SerializationUtil.get_dict(data, "auto_workflow"))
	character.last_active_utc = maxi(0, SerializationUtil.get_int(data, "last_active_utc", 0))
	character.last_verified_utc = maxi(0, SerializationUtil.get_int(data, "last_verified_utc", 0))
	character.map_id = StringName(SerializationUtil.get_string(data, "map_id", String(MapCatalog.TOWN_ID)))
	for entry: Variant in SerializationUtil.get_array(data, "visited_maps"):
		character.visited_maps.append(StringName(str(entry)))
	character.map_kill_counts = SerializationUtil.get_count_map(data, "map_kill_counts")
	character.quest_log = QuestLog.from_dict(SerializationUtil.get_dict(data, "quest_log"))
	return character


static func _workflow_from(data: Dictionary) -> AutoWorkflow:
	return null if data.is_empty() else AutoWorkflow.from_dict(data)


func _ensure_belt() -> void:
	while potion_belt.size() < BELT_SLOTS_MAX:
		potion_belt.append(PotionBeltSlot.new())


func _ensure_loadouts() -> void:
	while spec_loadouts.size() < SPEC_LOADOUT_SLOTS:
		spec_loadouts.append(SpecLoadout.create(_default_loadout_name(spec_loadouts.size())))


static func _default_loadout_name(index: int) -> String:
	return "Spec %d" % (index + 1)
