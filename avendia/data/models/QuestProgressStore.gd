class_name QuestProgressStore
extends RefCounted
## Active / completed quests plus per-objective progress. Used as the account's
## `quest_store` (Orange chain + legacy_skill_points + once-per-account tutorial tips)
## and for each character's Yellow side quests (QuestLog.yellow).

var active: Array[StringName] = []
var completed: Array[StringName] = []
## "quest_id:objective_index" -> progress.
var progress: Dictionary[StringName, int] = {}
## Quests the player has heard about (offered by an NPC or auto-accepted): only these
## appear in the Quest Log.
var discovered: Array[StringName] = []
## Account store only: skill points granted to EVERY character by Orange skill-point chains.
var legacy_skill_points: int = 0
## Account store only: tutorial tips already shown (TutorialRules ids), once per account.
var tutorials_seen: Array[StringName] = []


func has_seen_tutorial(tip_id: StringName) -> bool:
	return tutorials_seen.has(tip_id)


func mark_tutorial_seen(tip_id: StringName) -> void:
	if not tutorials_seen.has(tip_id):
		tutorials_seen.append(tip_id)


static func make_key(quest_id: StringName, index: int) -> StringName:
	return StringName("%s:%d" % [quest_id, index])


func is_active(quest_id: StringName) -> bool:
	return active.has(quest_id)


func is_completed(quest_id: StringName) -> bool:
	return completed.has(quest_id)


func get_progress(quest_id: StringName, index: int) -> int:
	return progress.get(make_key(quest_id, index), 0)


func set_progress(quest_id: StringName, index: int, value: int) -> void:
	progress[make_key(quest_id, index)] = maxi(0, value)


func is_discovered(quest_id: StringName) -> bool:
	return discovered.has(quest_id) or active.has(quest_id) or completed.has(quest_id)


## Returns true if newly discovered.
func discover(quest_id: StringName) -> bool:
	if discovered.has(quest_id):
		return false
	discovered.append(quest_id)
	return true


func accept(quest_id: StringName) -> void:
	if not active.has(quest_id) and not completed.has(quest_id):
		active.append(quest_id)


func finish(quest_id: StringName, objective_count: int) -> void:
	active.erase(quest_id)
	if not completed.has(quest_id):
		completed.append(quest_id)
	for i: int in objective_count:
		progress.erase(make_key(quest_id, i))


func to_dict() -> Dictionary:
	var active_names: Array[String] = []
	for id: StringName in active:
		active_names.append(String(id))
	var done_names: Array[String] = []
	for id: StringName in completed:
		done_names.append(String(id))
	var seen_names: Array[String] = []
	for id: StringName in discovered:
		seen_names.append(String(id))
	var tip_names: Array[String] = []
	for tip: StringName in tutorials_seen:
		tip_names.append(String(tip))
	return {
		"legacy_skill_points": legacy_skill_points,
		"tutorials_seen": tip_names,
		"discovered": seen_names,
		"active": active_names,
		"completed": done_names,
		"progress": SerializationUtil.count_map_to_dict(progress),
	}


static func from_dict(data: Dictionary) -> QuestProgressStore:
	var store: QuestProgressStore = QuestProgressStore.new()
	for entry: Variant in SerializationUtil.get_array(data, "active"):
		store.active.append(StringName(str(entry)))
	for entry: Variant in SerializationUtil.get_array(data, "completed"):
		store.completed.append(StringName(str(entry)))
	for entry: Variant in SerializationUtil.get_array(data, "discovered"):
		store.discovered.append(StringName(str(entry)))
	store.progress = SerializationUtil.get_count_map(data, "progress")
	store.legacy_skill_points = maxi(0, SerializationUtil.get_int(data, "legacy_skill_points", 0))
	for entry: Variant in SerializationUtil.get_array(data, "tutorials_seen"):
		store.tutorials_seen.append(StringName(str(entry)))
	return store
