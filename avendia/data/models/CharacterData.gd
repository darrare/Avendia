class_name CharacterData
extends RefCounted
## Persistent per-character state (one roster slot). Mutable runtime model with
## explicit to_dict()/from_dict() so SaveManager (Phase 4A) can write save_data.json.

## v2: skill ranks moved into spec_loadouts; unspent points are derived.
## v3: equipment (10-slot paper doll) and the Auto-Potion Belt.
## v4: Auto Mode settings and the per-character offline clock (last_active_utc).
const SCHEMA_VERSION: int = 5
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
## A Healing Draught on the belt fires when HP falls below this fraction of Max HP.
var auto_heal_threshold: float = 0.35
## Auto Mode (Phase 4B). The focus is the character's last MANUAL activity and
## decides what it does while Auto and while offline: monster hunting (COMBAT) or
## endless harvesting (GATHER). Set by AutoController.record_activity().
var auto_enabled: bool = false
## This character's own bag and gold (items move between characters through the Account Bank).
var bag: ItemBag = ItemBag.new()
var gold: int = 0
var auto_focus: StringName = AutoWorkflow.FOCUS_COMBAT
## GatherTable node id harvested in Gather Mode ("" = nearest / default node).
var gather_node_id: StringName = &""
## Player-authored workflows per focus; null falls back to the class preset.
var custom_combat_workflow: AutoWorkflow = null
var custom_gather_workflow: AutoWorkflow = null
## Unix UTC seconds of the last moment this character was the one being played
## (or last collected offline gains). Offline time banks from here (GameClock).
## 0 = never stamped (new character): no offline time.
var last_active_utc: int = 0
## Zone 1 progression (Phase 5A). Each character remembers its own map and must
## clear every map itself (kills per map) before the next opens for it.
var map_id: StringName = &"map_z1_m1"
## Maps this character has entered (Greenhollow Village must be seen before Dewcap Glade).
var visited_maps: Array[StringName] = []
## Runtime copy of AccountData.legacy_skill_points (Teal quest rewards), set by AccountManager.
var account_skill_points: int = 0
var map_kills: Dictionary[StringName, int] = {}
## Yellow one-time side quests are per character.
var yellow: QuestProgressStore = QuestProgressStore.new()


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
		"bonus_skill_points": bonus_skill_points,
		"spec_loadouts": loadouts,
		"active_loadout_index": active_loadout_index,
		"current_resource": current_resource,
		"equipment": _equipment_to_dict(),
		"potion_belt": _belt_to_array(),
		"belt_slots_unlocked": belt_slots_unlocked,
		"auto_heal_threshold": auto_heal_threshold,
		"bag": bag.to_dict(),
		"gold": gold,
		"auto_focus": String(auto_focus),
		"gather_node_id": String(gather_node_id),
		"custom_combat_workflow": custom_combat_workflow.to_dict() if custom_combat_workflow != null else {},
		"custom_gather_workflow": custom_gather_workflow.to_dict() if custom_gather_workflow != null else {},
		"last_active_utc": last_active_utc,
		"map_id": String(map_id),
		"visited_maps": _visited_to_array(),
		"map_kills": SerializationUtil.count_map_to_dict(map_kills),
		"yellow": yellow.to_dict(),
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

	character.auto_heal_threshold = clampf(SerializationUtil.get_float(data, "auto_heal_threshold", 0.35), 0.1, 0.9)
	character.bag = ItemBag.from_dict(SerializationUtil.get_dict(data, "bag"))
	character.gold = maxi(0, SerializationUtil.get_int(data, "gold", 0))
	var saved_focus: StringName = StringName(SerializationUtil.get_string(data, "auto_focus", "COMBAT"))
	character.auto_focus = saved_focus if saved_focus == AutoWorkflow.FOCUS_GATHER else AutoWorkflow.FOCUS_COMBAT
	var saved_node: StringName = StringName(SerializationUtil.get_string(data, "gather_node_id", ""))
	character.gather_node_id = saved_node if GatherTable.is_valid(saved_node) else &""
	character.custom_combat_workflow = _workflow_from(SerializationUtil.get_dict(data, "custom_combat_workflow"))
	character.custom_gather_workflow = _workflow_from(SerializationUtil.get_dict(data, "custom_gather_workflow"))
	character.last_active_utc = maxi(0, SerializationUtil.get_int(data, "last_active_utc", 0))
	character.map_id = StringName(SerializationUtil.get_string(data, "map_id", "map_z1_m1"))
	for entry: Variant in SerializationUtil.get_array(data, "visited_maps"):
		character.visited_maps.append(StringName(str(entry)))
	character.map_kills = SerializationUtil.get_count_map(data, "map_kills")
	character.yellow = QuestProgressStore.from_dict(SerializationUtil.get_dict(data, "yellow"))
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
