class_name AutoCondition
extends RefCounted
## One "if" of a Condition -> Action rule. Plain data plus evaluate(), with
## explicit to_dict()/from_dict() so workflows can be saved and shared as JSON.

const ALWAYS: StringName = &"ALWAYS"
const HP_BELOW_PCT: StringName = &"HP_BELOW_PCT"
const RESOURCE_ABOVE_PCT: StringName = &"RESOURCE_ABOVE_PCT"
const RESOURCE_BELOW_PCT: StringName = &"RESOURCE_BELOW_PCT"
const SKILL_READY: StringName = &"SKILL_READY"
const TARGET_IN_RANGE: StringName = &"TARGET_IN_RANGE"
const TARGET_BEYOND_RANGE: StringName = &"TARGET_BEYOND_RANGE"
const NO_TARGET: StringName = &"NO_TARGET"
const ENEMIES_IN_RANGE_AT_LEAST: StringName = &"ENEMIES_IN_RANGE_AT_LEAST"
const TARGET_HP_BELOW_PCT: StringName = &"TARGET_HP_BELOW_PCT"
const AT_GATHER_NODE: StringName = &"AT_GATHER_NODE"
const NOT_AT_GATHER_NODE: StringName = &"NOT_AT_GATHER_NODE"
const ALL_TYPES: Array[StringName] = [ALWAYS, HP_BELOW_PCT, RESOURCE_ABOVE_PCT, RESOURCE_BELOW_PCT, SKILL_READY,
		TARGET_IN_RANGE, TARGET_BEYOND_RANGE, NO_TARGET, ENEMIES_IN_RANGE_AT_LEAST, TARGET_HP_BELOW_PCT,
		AT_GATHER_NODE, NOT_AT_GATHER_NODE]

var type: StringName = ALWAYS
## Skill slot for SKILL_READY (0 = basic, 1..4 = actives).
var slot: int = 0
## Ratio threshold (0..1) for the *_PCT conditions.
var value: float = 0.0
## Horizontal reach in px for the target/enemy conditions.
var range_px: float = 0.0
## Minimum enemy count for ENEMIES_IN_RANGE_AT_LEAST.
var count: int = 1


static func make(new_type: StringName, new_value: float = 0.0, new_slot: int = 0, new_range: float = 0.0, new_count: int = 1) -> AutoCondition:
	var condition: AutoCondition = AutoCondition.new()
	condition.type = new_type
	condition.value = new_value
	condition.slot = new_slot
	condition.range_px = new_range
	condition.count = new_count
	return condition


func evaluate(ctx: AutoContext) -> bool:
	match type:
		ALWAYS:
			return true
		HP_BELOW_PCT:
			return ctx.hp_ratio < value
		RESOURCE_ABOVE_PCT:
			return ctx.resource_ratio > value
		RESOURCE_BELOW_PCT:
			return ctx.resource_ratio < value
		SKILL_READY:
			return ctx.is_skill_ready(slot)
		TARGET_IN_RANGE:
			return ctx.has_target() and ctx.target_in_reach(range_px)
		TARGET_BEYOND_RANGE:
			return ctx.has_target() and not ctx.target_in_reach(range_px)
		NO_TARGET:
			return not ctx.has_target()
		ENEMIES_IN_RANGE_AT_LEAST:
			return ctx.count_enemies_within(range_px) >= count
		TARGET_HP_BELOW_PCT:
			return ctx.has_target() and ctx.target_health_ratio < value
		AT_GATHER_NODE:
			return ctx.at_gather_node
		NOT_AT_GATHER_NODE:
			return not ctx.at_gather_node
	return false


func to_dict() -> Dictionary:
	return {"type": String(type), "slot": slot, "value": value, "range_px": range_px, "count": count}


static func from_dict(data: Dictionary) -> AutoCondition:
	var condition: AutoCondition = AutoCondition.new()
	var saved_type: StringName = StringName(SerializationUtil.get_string(data, "type", "ALWAYS"))
	condition.type = saved_type if ALL_TYPES.has(saved_type) else ALWAYS
	condition.slot = clampi(SerializationUtil.get_int(data, "slot", 0), 0, SkillController.SLOT_COUNT - 1)
	condition.value = SerializationUtil.get_float(data, "value", 0.0)
	condition.range_px = maxf(0.0, SerializationUtil.get_float(data, "range_px", 0.0))
	condition.count = maxi(1, SerializationUtil.get_int(data, "count", 1))
	return condition
