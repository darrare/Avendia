class_name QuestCatalog
extends RefCounted
## Loads every QuestDef (folder scan) in file order (o1..o6, y1.., b1..).

const QUESTS_DIR: String = "res://data/defs/quests/"

static var _loaded: bool = false
static var _quests: Dictionary[StringName, QuestDef] = {}
static var _order: Array[StringName] = []


static func get_quest(id: StringName) -> QuestDef:
	_ensure_loaded()
	return _quests.get(id, null)


static func get_by_type(quest_type: StringName) -> Array[QuestDef]:
	_ensure_loaded()
	var result: Array[QuestDef] = []
	for id: StringName in _order:
		if _quests[id].quest_type == quest_type:
			result.append(_quests[id])
	return result


static func get_by_giver(giver_id: StringName) -> Array[QuestDef]:
	_ensure_loaded()
	var result: Array[QuestDef] = []
	for id: StringName in _order:
		var def: QuestDef = _quests[id]
		if def.giver_id == giver_id or def.get_turn_in_id() == giver_id:
			result.append(def)
	return result


static func get_all() -> Array[QuestDef]:
	_ensure_loaded()
	var result: Array[QuestDef] = []
	for id: StringName in _order:
		result.append(_quests[id])
	return result


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for res: Resource in ContentLoader.load_dir(QUESTS_DIR):
		var quest: QuestDef = res as QuestDef
		if quest != null:
			_quests[quest.id] = quest
			_order.append(quest.id)
