class_name SpecLoadout
extends RefCounted
## One saved skill-tree build: allocated nodes (node_id -> rank) AND the 5 equipped hotbar
## skill ids (docs/Classes/class_rules.md §3). A character owns CharacterData.SPEC_LOADOUT_SLOTS
## of these; each spends the character's full skill-point budget independently, and the active
## one is what applies in combat.

## Slot 0 is the free Basic skill (Shift); slots 1..4 are the empty hotbar slots (Ctrl, X, A, D)
## filled from unlocked ACTIVE_SKILL nodes.
const HOTBAR_SLOTS: int = 5

var display_name: String = ""
var ranks: Dictionary[StringName, int] = {}
## Skill id per hotbar slot (&"" = empty). Slot 0 is resolved to the class Basic skill.
var equipped_skills: Array[StringName] = []
## True for a loadout loaded without `equipped_skills` (pre-Phase 2 save): SkillTreeRules
## auto-fills the bar once from the allocated ACTIVE nodes.
var needs_equip_migration: bool = false


func _init() -> void:
	_ensure_slots()


static func create(new_name: String) -> SpecLoadout:
	var loadout: SpecLoadout = SpecLoadout.new()
	loadout.display_name = new_name
	return loadout


func get_rank(node_id: StringName) -> int:
	return ranks.get(node_id, 0)


func set_rank(node_id: StringName, rank: int) -> void:
	if rank <= 0:
		ranks.erase(node_id)
	else:
		ranks[node_id] = rank


## Vertical slice: every node rank costs exactly 1 skill point.
func get_spent_points() -> int:
	var total: int = 0
	for node_id: StringName in ranks:
		total += ranks[node_id]
	return total


func get_equipped(slot: int) -> StringName:
	return equipped_skills[slot] if slot >= 0 and slot < equipped_skills.size() else &""


func set_equipped(slot: int, skill_id: StringName) -> void:
	if slot >= 0 and slot < HOTBAR_SLOTS:
		equipped_skills[slot] = skill_id


## Hotbar slot holding `skill_id`, or -1.
func find_equipped_slot(skill_id: StringName) -> int:
	return equipped_skills.find(skill_id) if skill_id != &"" else -1


func clear() -> void:
	ranks.clear()
	for slot: int in HOTBAR_SLOTS:
		equipped_skills[slot] = &""
	needs_equip_migration = false


func _ensure_slots() -> void:
	while equipped_skills.size() < HOTBAR_SLOTS:
		equipped_skills.append(&"")


func to_dict() -> Dictionary:
	var saved_ranks: Dictionary = {}
	for node_id: StringName in ranks:
		saved_ranks[String(node_id)] = ranks[node_id]
	var saved_equipped: Array[String] = []
	for skill_id: StringName in equipped_skills:
		saved_equipped.append(String(skill_id))
	return {"display_name": display_name, "ranks": saved_ranks, "equipped_skills": saved_equipped}


static func from_dict(data: Dictionary) -> SpecLoadout:
	var loadout: SpecLoadout = SpecLoadout.new()
	loadout.display_name = SerializationUtil.get_string(data, "display_name", "")
	loadout.ranks = ranks_from_dict(SerializationUtil.get_dict(data, "ranks"))
	if data.has("equipped_skills"):
		var saved: Array = SerializationUtil.get_array(data, "equipped_skills")
		for slot: int in mini(saved.size(), HOTBAR_SLOTS):
			loadout.equipped_skills[slot] = StringName(str(saved[slot]))
	else:
		loadout.needs_equip_migration = not loadout.ranks.is_empty()
	return loadout


static func ranks_from_dict(data: Dictionary) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for key: Variant in data:
		var rank: int = SerializationUtil.get_int(data, str(key), 0)
		if rank > 0:
			result[StringName(str(key))] = rank
	return result
