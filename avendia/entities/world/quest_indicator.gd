class_name QuestIndicator
extends Node2D
## Overhead quest marker: a bobbing orange `!` when the giver has a quest to accept and a
## gold `?` when a quest is ready to turn in. Lives inside an entity's `Visuals` node.

const OFFER_COLOR: Color = Color(1.0, 0.6, 0.15)
const READY_COLOR: Color = Color(1.0, 0.9, 0.25)

var giver_id: StringName = &""

var _label: Label
var _time: float = 0.0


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
	var mark: StringName = QuestGiverRules.get_indicator(giver_id, AccountManager.data, AccountManager.get_active_character())
	visible = mark != &""
	if visible:
		_label.text = String(mark)
		_label.add_theme_color_override(&"font_color", READY_COLOR if mark == QuestGiverRules.INDICATOR_READY else OFFER_COLOR)


func _on_character_changed(_character: CharacterData) -> void:
	refresh()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		position.y = _base_y() + sin(_time * 3.2) * 8.0


func _base_y() -> float:
	return -250.0
