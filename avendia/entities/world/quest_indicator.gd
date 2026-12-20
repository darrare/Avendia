class_name QuestIndicator
extends Node2D
## Overhead quest marker: a bobbing orange `!` when the giver has a quest to accept and a
## gold `?` when a quest is ready to turn in. Lives inside an entity's `Visuals` node.

const OFFER_COLOR: Color = Color(1.0, 0.6, 0.15)
const READY_COLOR: Color = Color(1.0, 0.9, 0.25)

var giver_id: StringName = &""

var _label: Label
var _time: float = 0.0
var _ready_pulse: bool = false


func _ready() -> void:
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(80.0, 80.0)
	_label.position = Vector2(-40.0, -40.0)
	_label.add_theme_font_size_override(&"font_size", 72)
	_label.add_theme_color_override(&"font_outline_color", Color(0.1, 0.05, 0.0))
	_label.add_theme_constant_override(&"outline_size", 14)
	add_child(_label)
	visible = false
	AccountManager.quests_changed.connect(refresh)
	AccountManager.active_character_changed.connect(_on_character_changed)
	AccountManager.unlocks_changed.connect(refresh)
	refresh()


func set_giver(new_giver_id: StringName) -> void:
	giver_id = new_giver_id
	if is_inside_tree():
		refresh()


func refresh() -> void:
	if giver_id == &"" or _label == null:
		visible = false
		return
	var character: CharacterData = AccountManager.get_active_character()
	var mark: StringName = QuestGiverRules.get_indicator(giver_id, AccountManager.data, character)
	visible = mark != &""
	_ready_pulse = false
	if visible:
		_label.text = String(mark)
		var color: Color = OFFER_COLOR
		var outline: Color = Color(0.1, 0.05, 0.0)
		if mark == QuestGiverRules.INDICATOR_READY:
			# Keeps the quest's own colour; "complete" is shown by the `?`, a bright outline and a pulse.
			var ready: Array[QuestDef] = QuestGiverRules.get_ready(giver_id, AccountManager.data, character)
			color = QuestDef.get_type_color(ready[0].quest_type) if not ready.is_empty() else READY_COLOR
			outline = Color(1.0, 1.0, 0.92)
			_ready_pulse = true
		_label.add_theme_color_override(&"font_color", color)
		_label.add_theme_color_override(&"font_outline_color", outline)


func _on_character_changed(_character: CharacterData) -> void:
	refresh()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		position.y = _base_y() + sin(_time * 3.2) * 8.0
		var pulse: float = 1.0 + (0.12 * sin(_time * 6.0) if _ready_pulse else 0.0)
		scale = Vector2(pulse, pulse)


func _base_y() -> float:
	return -250.0
