class_name AutoRule
extends RefCounted
## IF every condition passes THEN run the action. Rules sit in priority order
## inside an AutoWorkflow.

var label: String = ""
var enabled: bool = true
var conditions: Array[AutoCondition] = []
var action: AutoAction = AutoAction.new()


static func make(new_label: String, new_conditions: Array[AutoCondition], new_action: AutoAction) -> AutoRule:
	var rule: AutoRule = AutoRule.new()
	rule.label = new_label
	rule.conditions = new_conditions
	rule.action = new_action
	return rule


func matches(ctx: AutoContext) -> bool:
	if not enabled:
		return false
	for condition: AutoCondition in conditions:
		if not condition.evaluate(ctx):
			return false
	return true


func to_dict() -> Dictionary:
	var saved: Array[Dictionary] = []
	for condition: AutoCondition in conditions:
		saved.append(condition.to_dict())
	return {"label": label, "enabled": enabled, "conditions": saved, "action": action.to_dict()}


static func from_dict(data: Dictionary) -> AutoRule:
	var rule: AutoRule = AutoRule.new()
	rule.label = SerializationUtil.get_string(data, "label", "")
	rule.enabled = SerializationUtil.get_bool(data, "enabled", true)
	for entry: Variant in SerializationUtil.get_array(data, "conditions"):
		if entry is Dictionary:
			var entry_dict: Dictionary = entry
			rule.conditions.append(AutoCondition.from_dict(entry_dict))
	rule.action = AutoAction.from_dict(SerializationUtil.get_dict(data, "action"))
	return rule
