class_name QuestLog
extends RefCounted
## Account-wide quest state: the Orange mainline chain (done once per account),
## the unlock flags it grants, and the Blue repeatable kill banks.

## Banked kills never exceed this (the bank is only a turn-in counter).
const BLUE_BANK_CAP: int = 999

var orange: QuestProgressStore = QuestProgressStore.new()
var flags: Array[StringName] = []
## enemy_id -> banked kills not yet turned in (Blue quests).
var blue_kills: Dictionary[StringName, int] = {}
## Tutorial tips already shown (TutorialRules ids); account-wide: shown once per account.
var tutorials_seen: Array[StringName] = []
## Quests shown in the on-screen tracker (picked in the Quest Log, at most MAX_PINNED).
const MAX_PINNED: int = 5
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


func has_flag(flag: StringName) -> bool:
	return flag == &"" or flags.has(flag)


## Returns true if the flag was new.
func grant_flag(flag: StringName) -> bool:
	if flag == &"" or flags.has(flag):
		return false
	flags.append(flag)
	return true


func has_seen_tutorial(tip_id: StringName) -> bool:
	return tutorials_seen.has(tip_id)


func mark_tutorial_seen(tip_id: StringName) -> void:
	if not tutorials_seen.has(tip_id):
		tutorials_seen.append(tip_id)


func bank_kills(enemy_id: StringName, amount: int) -> void:
	blue_kills[enemy_id] = mini(BLUE_BANK_CAP, blue_kills.get(enemy_id, 0) + amount)


func get_banked_kills(enemy_id: StringName) -> int:
	return blue_kills.get(enemy_id, 0)


func spend_banked_kills(enemy_id: StringName, amount: int) -> void:
	blue_kills[enemy_id] = maxi(0, blue_kills.get(enemy_id, 0) - amount)


func to_dict() -> Dictionary:
	var flag_names: Array[String] = []
	for flag: StringName in flags:
		flag_names.append(String(flag))
	var tip_names: Array[String] = []
	for tip: StringName in tutorials_seen:
		tip_names.append(String(tip))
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
		"tutorials_seen": tip_names,
		"orange": orange.to_dict(),
		"flags": flag_names,
		"blue_kills": SerializationUtil.count_map_to_dict(blue_kills),
	}


static func from_dict(data: Dictionary) -> QuestLog:
	var log: QuestLog = QuestLog.new()
	log.orange = QuestProgressStore.from_dict(SerializationUtil.get_dict(data, "orange"))
	for entry: Variant in SerializationUtil.get_array(data, "flags"):
		log.flags.append(StringName(str(entry)))
	log.blue_kills = SerializationUtil.get_count_map(data, "blue_kills")
	for entry: Variant in SerializationUtil.get_array(data, "tutorials_seen"):
		log.tutorials_seen.append(StringName(str(entry)))
	for entry: Variant in SerializationUtil.get_array(data, "pinned"):
		log.pinned.append(StringName(str(entry)))
	for entry: Variant in SerializationUtil.get_array(data, "collapsed"):
		log.collapsed.append(StringName(str(entry)))
	log.tracker_minimized = bool(data.get("tracker_minimized", false))
	return log
