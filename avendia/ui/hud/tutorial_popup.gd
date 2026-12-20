class_name TutorialPopup
extends CanvasLayer
## Non-modal tip card at the bottom-centre. Tips queue up, dismiss with "Got it" (or on
## their own after AUTO_HIDE_SECONDS) and never block play.

signal tip_shown(tip_id: StringName)

const AUTO_HIDE_SECONDS: float = 14.0

var _queue: Array[StringName] = []
var _current: StringName = &""
var _timer: float = 0.0
var _panel: PanelContainer
var _title: Label
var _body: Label


func _ready() -> void:
	layer = 26
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.custom_minimum_size = Vector2(780.0, 0.0)
	# Centered at the bottom of the screen, growing upward so it never leaves the viewport.
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -390.0
	_panel.offset_right = 390.0
	_panel.offset_bottom = -150.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.05, 0.07, 0.12, 0.93), 12, 16.0)
	style.border_color = Color(1.0, 0.85, 0.4)
	style.set_border_width_all(2)
	_panel.add_theme_stylebox_override(&"panel", style)
	add_child(_panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	_panel.add_child(row)
	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)
	_title = UiKit.label("", 26, Color(1.0, 0.9, 0.5))
	text_box.add_child(_title)
	_body = UiKit.label("", 19, Color(0.9, 0.93, 1.0))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(_body)
	var button: Button = UiKit.button("Got it", 130.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_dismiss)
	row.add_child(button)
	_panel.visible = false


func queue_tip(tip_id: StringName) -> void:
	if tip_id != _current and not _queue.has(tip_id):
		_queue.append(tip_id)
	if _current == &"":
		_show_next()


func is_showing() -> bool:
	return _current != &""


func _process(delta: float) -> void:
	if _current == &"":
		return
	_timer -= delta
	if _timer <= 0.0:
		_dismiss()


func _show_next() -> void:
	if _queue.is_empty():
		_current = &""
		_panel.visible = false
		return
	_current = _queue.pop_front()
	var tip: Dictionary = TutorialRules.get_tip(_current)
	_title.text = str(tip.get("title", ""))
	_body.text = str(tip.get("text", ""))
	_timer = AUTO_HIDE_SECONDS
	_panel.visible = true
	tip_shown.emit(_current)


func _dismiss() -> void:
	_current = &""
	_show_next()
