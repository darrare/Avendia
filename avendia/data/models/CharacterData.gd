class_name CharacterData
extends RefCounted
## Persistent per-character state (one roster slot). Mutable runtime model with
## explicit to_dict()/from_dict() so SaveManager (Phase 4A) can write save_data.json.

## v2: skill ranks moved into spec_loadouts; unspent points are derived.
## v3: equipment (10-slot paper doll) and the Auto-Potion Belt.
const SCHEMA_VERSION: int = 3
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
	return maxi(0, level - 1) + bonus_skill_points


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
	}


func _equipment_to_dict() -> Dictionary:
	var out: Dictionary = {}
	for slot: StringName in equipment:
		out[String(slot)] = equipment[slot].to_dict()
	return out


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
	return character


func _ensure_belt() -> void:
	while potion_belt.size() < BELT_SLOTS_MAX:
		potion_belt.append(PotionBeltSlot.new())


func _ensure_loadouts() -> void:
	while spec_loadouts.size() < SPEC_LOADOUT_SLOTS:
		spec_loadouts.append(SpecLoadout.create(_default_loadout_name(spec_loadouts.size())))


static func _default_loadout_name(index: int) -> String:
	return "Spec %d" % (index + 1)
