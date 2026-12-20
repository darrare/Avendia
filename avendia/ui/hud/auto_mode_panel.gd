class_name AutoModePanel
extends HBoxContainer
## HUD control for Auto Mode: AUTO on/off plus a live status line showing the
## activity Auto continues (your last manual activity: Combat or Gather). These are screen-space
## Buttons (always reachable); the thumb-arc TouchScreenButtons hide while Auto runs.

var _controller: AutoController
var _auto_button: Button
var _status: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	_auto_button = UiKit.button("", 130.0)
	_auto_button.custom_minimum_size.y = 64.0
	add_child(_auto_button)
	_status = UiKit.label("", 18, Color(0.85, 0.95, 0.85))
	_status.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_status.add_theme_constant_override(&"outline_size", 5)
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_status)
	_auto_button.pressed.connect(func() -> void: _controller.toggle_enabled())


func bind(controller: AutoController) -> void:
	_controller = controller
	controller.auto_mode_changed.connect(func(_active: bool) -> void: _refresh())
	controller.focus_changed.connect(func(_focus: StringName) -> void: _refresh())
	_refresh()


func _process(_delta: float) -> void:
	if _controller != null and _controller.enabled:
		_status.text = "%s · %s · %d%%" % [_activity_text(), _controller.get_active_rule_label(), roundi(_controller.get_efficiency() * 100.0)]


func _refresh() -> void:
	_auto_button.text = "AUTO: ON  (T)" if _controller.enabled else "AUTO: OFF  (T)"
	_auto_button.modulate = Color(0.6, 1.0, 0.6) if _controller.enabled else Color.WHITE
	if not _controller.enabled:
		_status.text = "Manual · 100%% · Auto will %s" % _activity_text().to_lower()


func _activity_text() -> String:
	if _controller.focus == AutoWorkflow.FOCUS_GATHER:
		return "Gathering %s" % GatherTable.get_display_name(_controller.get_gather_node_id())
	return "Combat"
