class_name AutoAction
extends RefCounted
## The "then" of a rule. The AutoController turns it into virtual input.

const USE_SKILL: StringName = &"USE_SKILL"
const APPROACH_TARGET: StringName = &"APPROACH_TARGET"
const MOVE_TO_GATHER_NODE: StringName = &"MOVE_TO_GATHER_NODE"
const GATHER: StringName = &"GATHER"
const WAIT: StringName = &"WAIT"
const ALL_TYPES: Array[StringName] = [USE_SKILL, APPROACH_TARGET, MOVE_TO_GATHER_NODE, GATHER, WAIT]

var type: StringName = WAIT
## Skill slot for USE_SKILL.
var slot: int = 0
## Stop distance (px) for APPROACH_TARGET.
var range_px: float = 0.0


static func make(new_type: StringName, new_slot: int = 0, new_range: float = 0.0) -> AutoAction:
	var action: AutoAction = AutoAction.new()
	action.type = new_type
	action.slot = new_slot
	action.range_px = new_range
	return action


func to_dict() -> Dictionary:
	return {"type": String(type), "slot": slot, "range_px": range_px}


static func from_dict(data: Dictionary) -> AutoAction:
	var action: AutoAction = AutoAction.new()
	var saved_type: StringName = StringName(SerializationUtil.get_string(data, "type", "WAIT"))
	action.type = saved_type if ALL_TYPES.has(saved_type) else WAIT
	action.slot = clampi(SerializationUtil.get_int(data, "slot", 0), 0, SkillController.SLOT_COUNT - 1)
	action.range_px = maxf(0.0, SerializationUtil.get_float(data, "range_px", 0.0))
	return action
