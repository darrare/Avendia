class_name InteractWalker
extends Node
## Click/tap-to-interact: walks the (manually controlled) player to a clicked door, NPC,
## station or gather node with the same AutoNavigator Auto Mode uses (walk, jump, double
## jump, ladders, drop-through, lift skills), then runs `on_arrive`. Any manual movement,
## Auto Mode, a locked character, being stuck or a timeout cancels the walk.

const STOP_DX: float = 24.0
const TIMEOUT_SECONDS: float = 14.0

var _player: Player
var _navigator: AutoNavigator = AutoNavigator.new()
var _target: Node2D
var _goal: Vector2 = Vector2.ZERO
var _on_arrive: Callable
var _elapsed: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	assert(_player != null, "InteractWalker must be a child of Player.")
	set_physics_process(false)


func is_walking() -> bool:
	return is_physics_processing()


## Starts walking to `stand_point` (feet position). Returns false when walking is not
## possible (Auto Mode drives the character, or controls are locked).
func walk_to(target: Node2D, stand_point: Vector2, on_arrive: Callable) -> bool:
	if _player.controls_locked or _player.input.auto_active or _player.character == null:
		return false
	_target = target
	_goal = stand_point + Player.BODY_CENTER_OFFSET
	_on_arrive = on_arrive
	_elapsed = 0.0
	_navigator.reset_stuck()
	set_physics_process(true)
	return true


func cancel() -> void:
	if is_physics_processing():
		set_physics_process(false)
	_player.input.stop_walking()
	_target = null
	_on_arrive = Callable()


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target) or _player.controls_locked or _player.input.auto_active \
			or _player.input.has_manual_move_input() or _player.gathering:
		cancel()
		return
	_elapsed += delta
	if _elapsed > TIMEOUT_SECONDS or _navigator.stuck or _navigator.unreachable:
		AccountManager.notify_blocked("Can't reach that")
		cancel()
		return
	_navigator.configure_lift(_player)
	_player.input.walking = true
	_player.input.virtual_axis = Vector2.ZERO
	if _navigator.step(_player, _goal, STOP_DX, delta):
		var callback: Callable = _on_arrive
		cancel()
		if callback.is_valid():
			callback.call()
