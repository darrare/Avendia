class_name PlayerInput
extends RefCounted
## Single input source for the Player. Manual play reads the InputMap exactly as
## before; while Auto Mode is active the AutoController writes virtual values here
## instead, so the same movement states and SkillController run unchanged.

const DIRECTION_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const AXIS_THRESHOLD: float = 0.5

var auto_active: bool = false
## True while a death popup (or other modal state) owns the character: nothing is readable.
var locked: bool = false
## Click-to-interact walking (InteractWalker): manual play, but the virtual stick/buttons
## written by an AutoNavigator are honoured until the player presses a direction.
var walking: bool = false
var virtual_axis: Vector2 = Vector2.ZERO
var _virtual_held: Dictionary[StringName, bool] = {}
var _virtual_pressed: Dictionary[StringName, bool] = {}


func get_axis_x() -> float:
	if locked:
		return 0.0
	if auto_active:
		return virtual_axis.x
	var manual: float = Input.get_axis(&"move_left", &"move_right")
	return virtual_axis.x if walking and absf(manual) < 0.1 else manual


func get_axis_y() -> float:
	if locked:
		return 0.0
	if auto_active:
		return virtual_axis.y
	var manual: float = Input.get_axis(&"move_up", &"move_down")
	return virtual_axis.y if walking and absf(manual) < 0.1 else manual


## True when the player pressed a movement key/stick themselves (cancels walk-to-interact).
func has_manual_move_input() -> bool:
	if auto_active:
		return false
	return absf(Input.get_axis(&"move_left", &"move_right")) >= 0.1 or absf(Input.get_axis(&"move_up", &"move_down")) >= 0.1


func is_held(action: StringName) -> bool:
	if locked:
		return false
	if auto_active:
		return _virtual_is_held(action)
	return Input.is_action_pressed(action) or (walking and _virtual_is_held(action))


func _virtual_is_held(action: StringName) -> bool:
	match action:
		&"move_left":
			return virtual_axis.x < -AXIS_THRESHOLD
		&"move_right":
			return virtual_axis.x > AXIS_THRESHOLD
		&"move_up":
			return virtual_axis.y < -AXIS_THRESHOLD
		&"move_down":
			return virtual_axis.y > AXIS_THRESHOLD
	return _virtual_held.get(action, false)


## One-shot press, consumed by the first reader in either mode (so a virtual jump
## produces exactly one buffered jump, and a click on a gather node can press Interact).
func is_just_pressed(action: StringName) -> bool:
	if locked:
		_virtual_pressed.erase(action)
		return false
	if _virtual_pressed.get(action, false):
		_virtual_pressed.erase(action)
		return true
	return not auto_active and Input.is_action_just_pressed(action)


# --- Writers (AutoController only) -------------------------------------------

func set_held(action: StringName, held: bool) -> void:
	if held:
		_virtual_held[action] = true
	else:
		_virtual_held.erase(action)


func press_once(action: StringName) -> void:
	_virtual_pressed[action] = true


func stop_walking() -> void:
	walking = false
	virtual_axis = Vector2.ZERO
	_virtual_held.clear()


func clear_virtual() -> void:
	virtual_axis = Vector2.ZERO
	_virtual_held.clear()
	_virtual_pressed.clear()
