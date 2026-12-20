class_name SkillTreeNodeButton
extends Button
## One Job Web node: name + rank, styled by allocation state and type. Root / Active skill nodes
## are large rounded squares, Modifiers smaller rounded squares tinted by their skill, Milestone
## keystones gold-rimmed squares and stat bridges circles.

signal selected(node_id: StringName)
signal learn_requested(node_id: StringName)
signal refund_requested(node_id: StringName)

enum State { UNAVAILABLE, AVAILABLE, PARTIAL, MAXED, EXCLUSIVE_LOCKED }

const SIZE: Vector2 = Vector2(112.0, 112.0)

var node_def: SkillNodeDef
var tint: Color = Color.WHITE
var _name_label: Label
var _rank_label: Label
var _state: State = State.UNAVAILABLE
var _selected: bool = false


func setup(new_node_def: SkillNodeDef, new_tint: Color) -> void:
	node_def = new_node_def
	tint = new_tint
	custom_minimum_size = SIZE
	size = SIZE
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "%s\n%s" % [node_def.display_name, node_def.description]  # the panel replaces it with the live tooltip
	_name_label = _make_label(16, VERTICAL_ALIGNMENT_CENTER, Vector2(8.0, 6.0), SIZE - Vector2(16.0, 34.0))
	_name_label.text = node_def.display_name
	_rank_label = _make_label(18, VERTICAL_ALIGNMENT_BOTTOM, Vector2(8.0, 6.0), SIZE - Vector2(16.0, 14.0))
	pressed.connect(func() -> void: selected.emit(node_def.id))
	gui_input.connect(_on_gui_input)
	_apply_style()


func set_state(state: State, rank: int, is_selected: bool) -> void:
	_state = state
	_selected = is_selected
	_rank_label.text = "LOCKED" if state == State.EXCLUSIVE_LOCKED else "%d / %d" % [rank, node_def.max_rank]
	_apply_style()


func _on_gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_RIGHT:
		selected.emit(node_def.id)
		refund_requested.emit(node_def.id)
		accept_event()
	elif mouse.button_index == MOUSE_BUTTON_LEFT and mouse.double_click:
		learn_requested.emit(node_def.id)
		accept_event()


func _apply_style() -> void:
	var fill: Color
	var border: Color
	var text_alpha: float = 1.0
	match _state:
		State.MAXED:
			fill = tint.darkened(0.15)
			border = Color(1.0, 0.85, 0.35)
		State.PARTIAL:
			fill = tint.darkened(0.35)
			border = Color(1.0, 0.85, 0.35)
		State.AVAILABLE:
			fill = tint.darkened(0.62)
			border = tint.lightened(0.25)
		State.EXCLUSIVE_LOCKED:
			fill = Color(0.1, 0.1, 0.13)
			border = Color(0.3, 0.3, 0.36)
			text_alpha = 0.45
		_:
			fill = Color(0.14, 0.15, 0.2)
			border = Color(0.38, 0.4, 0.5)
			text_alpha = 0.7
	if node_def.is_milestone() and _state != State.MAXED and _state != State.PARTIAL:
		border = Color(0.85, 0.7, 0.25) if _state == State.AVAILABLE else border
	if _selected:
		border = Color.WHITE
	var radius: int = roundi(SIZE.x * 0.5)
	match node_def.node_type:
		SkillNodeDef.MODIFIER:
			radius = 16
		SkillNodeDef.ROOT_SKILL, SkillNodeDef.ACTIVE_SKILL:
			radius = 30
		SkillNodeDef.MILESTONE:
			radius = 6
	for style_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = fill.lightened(0.08) if style_name == "hover" else fill
		box.border_color = border
		box.set_border_width_all(5 if _selected else 3)
		box.set_corner_radius_all(radius)
		add_theme_stylebox_override(style_name, box)
	_name_label.modulate.a = text_alpha
	_rank_label.modulate.a = text_alpha


func _make_label(font_size: int, v_align: VerticalAlignment, at: Vector2, label_size: Vector2) -> Label:
	var settings: LabelSettings = LabelSettings.new()
	settings.font_size = font_size
	settings.outline_size = 4
	settings.outline_color = Color(0.02, 0.02, 0.05)
	var label: Label = Label.new()
	label.label_settings = settings
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = v_align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = at
	label.size = label_size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
