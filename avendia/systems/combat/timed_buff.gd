class_name TimedBuff
extends RefCounted
## A temporary stat bonus (Warlord's Cry, Aether Surge, Vanguard Rush DR, ...).

var buff_id: StringName = &""
var display_name: String = ""
var duration: float = 0.0
var remaining: float = 0.0
var modifiers: Dictionary[StringName, float] = {}


static func create(new_id: StringName, new_name: String, new_duration: float, new_modifiers: Dictionary[StringName, float]) -> TimedBuff:
	var buff: TimedBuff = TimedBuff.new()
	buff.buff_id = new_id
	buff.display_name = new_name
	buff.duration = new_duration
	buff.remaining = new_duration
	buff.modifiers = new_modifiers
	return buff
