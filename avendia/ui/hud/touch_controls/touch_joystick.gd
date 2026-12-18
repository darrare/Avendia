class_name TouchJoystick
extends Node2D
## Multi-touch virtual joystick. Tracks one finger by touch index (so the other
## thumb stays free for the TouchScreenButton arc) and drives the movement
## InputMap actions, so gameplay code never knows the input came from touch.

@export var radius: float = 140.0
## Touches starting within radius * capture_scale grab the stick.
@export var capture_scale: float = 1.35
@export var dead_zone: float = 0.2
## Up/Down only register past this deflection (avoids accidental ladder grabs / drops).
@export var vertical_threshold: float = 0.6

var _touch_index: int = -1
var _vector: Vector2 = Vector2.ZERO
var _held: Dictionary[StringName, bool] = {}

var _knob: Polygon2D


func _ready() -> void:
	var base: Polygon2D = Polygon2D.new()
	base.polygon = PolyUtil.circle(radius)
	base.color = Color(0.1, 0.12, 0.2, 0.35)
	add_child(base)
	add_child(PolyUtil.outline(radius, 5.0, Color(1.0, 1.0, 1.0, 0.45)))
	_knob = Polygon2D.new()
	_knob.polygon = PolyUtil.circle(radius * 0.42)
	_knob.color = Color(0.85, 0.9, 1.0, 0.7)
	add_child(_knob)


func get_vector() -> Vector2:
	return _vector


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and _touch_index == -1 and to_local(touch.position).length() <= radius * capture_scale:
			_touch_index = touch.index
			_update_from(touch.position)
		elif not touch.pressed and touch.index == _touch_index:
			release()
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and drag.index == _touch_index:
		_update_from(drag.position)


func release() -> void:
	_touch_index = -1
	_vector = Vector2.ZERO
	if _knob != null:
		_knob.position = Vector2.ZERO
	for action: StringName in _held.keys():
		Input.action_release(action)
	_held.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release()


func _update_from(screen_position: Vector2) -> void:
	_vector = (to_local(screen_position) / radius).limit_length(1.0)
	_knob.position = _vector * radius
	var x: float = _vector.x if absf(_vector.x) > dead_zone else 0.0
	_set_action(&"move_left", maxf(0.0, -x))
	_set_action(&"move_right", maxf(0.0, x))
	_set_action(&"move_up", 1.0 if _vector.y < -vertical_threshold else 0.0)
	_set_action(&"move_down", 1.0 if _vector.y > vertical_threshold else 0.0)


func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
		_held[action] = true
	elif _held.has(action):
		Input.action_release(action)
		_held.erase(action)
