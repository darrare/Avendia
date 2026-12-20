class_name QuestLog
extends RefCounted
## Per-character quest state (CharacterData.quest_log): Yellow one-off side quests, the
## Blue repeatable kill bank, and this character's Quest Tracker pins. Orange quests,
## UnlockFlags and legacy_skill_points are account-wide (AccountData).

## Banked kills never exceed this (the bank is only a turn-in counter).
const BLUE_BANK_CAP: int = 999
## Quests shown in the on-screen tracker (picked in the Quest Log, at most MAX_PINNED).
const MAX_PINNED: int = 5

var yellow: QuestProgressStore = QuestProgressStore.new()
## enemy_id -> banked kills not yet turned in (Blue quests).
var blue_kills: Dictionary[StringName, int] = {}
var pinned: Array[StringName] = []
## Pinned quests whose detail lines are folded away in the tracker.
var collapsed: Array[StringName] = []
var tracker_minimized: bool = false


func is_pinned(quest_id: StringName) -> bool:
	return pinned.has(quest_id)


## Pins (or unpins) a quest. Returns false when the tracker is full.
func set_pinned(quest_id: StringName, value: bool) -> bool:
	if value:
		if pinned.has(quest_id):
			return true
		if pinned.size() >= MAX_PINNED:
			return false
		pinned.append(quest_id)
	else:
		pinned.erase(quest_id)
		collapsed.erase(quest_id)
	return true


func toggle_collapsed(quest_id: StringName) -> void:
	if collapsed.has(quest_id):
		collapsed.erase(quest_id)
	else:
		collapsed.append(quest_id)


func bank_kills(enemy_id: StringName, amount: int) -> void:
	var banked: int = blue_kills.get(enemy_id, 0)
	blue_kills[enemy_id] = mini(BLUE_BANK_CAP, banked + amount)


func get_banked_kills(enemy_id: StringName) -> int:
	return blue_kills.get(enemy_id, 0)


func spend_banked_kills(enemy_id: StringName, amount: int) -> void:
	var banked: int = blue_kills.get(enemy_id, 0)
	blue_kills[enemy_id] = maxi(0, banked - amount)


func to_dict() -> Dictionary:
	var pin_names: Array[String] = []
	for pin: StringName in pinned:
		pin_names.append(String(pin))
	var collapsed_names: Array[String] = []
	for entry: StringName in collapsed:
		collapsed_names.append(String(entry))
	return {
		"pinned": pin_names,
		"collapsed": collapsed_names,
		"tracker_minimized": tracker_minimized,
		"yellow": yellow.to_dict(),
		"blue_kills": SerializationUtil.count_map_to_dict(blue_kills),
	}


static func from_dict(data: Dictionary) -> QuestLog:
	var quest_log: QuestLog = QuestLog.new()
	quest_log.yellow = QuestProgressStore.from_dict(SerializationUtil.get_dict(data, "yellow"))
	quest_log.blue_kills = SerializationUtil.get_count_map(data, "blue_kills")
	for entry: Variant in SerializationUtil.get_array(data, "pinned"):
		quest_log.pinned.append(StringName(str(entry)))
	for entry: Variant in SerializationUtil.get_array(data, "collapsed"):
		quest_log.collapsed.append(StringName(str(entry)))
	quest_log.tracker_minimized = SerializationUtil.get_bool(data, "tracker_minimized", false)
	return quest_log
