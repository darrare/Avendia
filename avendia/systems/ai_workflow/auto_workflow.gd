class_name AutoWorkflow
extends RefCounted
## An ordered list of Condition -> Action rules for one focus (Combat or Gather).
## Class default presets (AutoPresets) are workflows too; players will later edit
## and share custom ones as JSON ("Auto Workflows") via to_json()/from_json().

const FOCUS_COMBAT: StringName = &"COMBAT"
const FOCUS_GATHER: StringName = &"GATHER"
const SCHEMA_VERSION: int = 1

var id: String = ""
var display_name: String = ""
var focus: StringName = FOCUS_COMBAT
var rules: Array[AutoRule] = []


func to_dict() -> Dictionary:
	var saved: Array[Dictionary] = []
	for rule: AutoRule in rules:
		saved.append(rule.to_dict())
	return {"schema_version": SCHEMA_VERSION, "id": id, "display_name": display_name, "focus": String(focus), "rules": saved}


static func from_dict(data: Dictionary) -> AutoWorkflow:
	var workflow: AutoWorkflow = AutoWorkflow.new()
	workflow.id = SerializationUtil.get_string(data, "id", "")
	workflow.display_name = SerializationUtil.get_string(data, "display_name", "")
	var saved_focus: StringName = StringName(SerializationUtil.get_string(data, "focus", "COMBAT"))
	workflow.focus = saved_focus if saved_focus == FOCUS_GATHER else FOCUS_COMBAT
	for entry: Variant in SerializationUtil.get_array(data, "rules"):
		if entry is Dictionary:
			var entry_dict: Dictionary = entry
			workflow.rules.append(AutoRule.from_dict(entry_dict))
	return workflow


func to_json() -> String:
	return JSON.stringify(to_dict(), "\t")


## Returns null if `text` is not a JSON object.
static func from_json(text: String) -> AutoWorkflow:
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return null
	var parsed: Variant = json.data
	if parsed is Dictionary:
		var data: Dictionary = parsed
		return from_dict(data)
	return null
