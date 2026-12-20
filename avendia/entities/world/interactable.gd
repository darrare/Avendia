class_name Interactable
extends Area2D
## Base class of everything the player uses with Interact (E) or a click/tap:
## portals, town stations and quest NPCs. Standing inside the area + E interacts;
## clicking while inside interacts; clicking from afar walks there first
## (InteractWalker) and then interacts. Subclasses override `can_interact()` and
## `interact()`.

## Interact presses are ignored briefly after arriving on a map so the player who
## spawns on a portal does not bounce straight back.
const ARRIVAL_LOCKOUT_MSEC: int = 400

static var _lockout_until_msec: int = 0

## Extra x offset (from the node origin) the player should walk to.
@export var stand_offset_x: float = 0.0

var _player_inside: bool = false


static func begin_arrival_lockout() -> void:
	_lockout_until_msec = Time.get_ticks_msec() + ARRIVAL_LOCKOUT_MSEC


func _ready() -> void:
	collision_layer = PhysicsLayers.BIT_INTERACTABLE
	collision_mask = PhysicsLayers.BIT_PLAYER_BODY
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	input_pickable = true
	input_event.connect(_on_input_event)


## Where the player should stand (feet) to use this.
func get_stand_point() -> Vector2:
	return global_position + Vector2(stand_offset_x, 0.0)


## "" when usable, else the reason shown to the player.
func can_interact() -> String:
	return ""


func interact() -> void:
	pass


func try_interact() -> void:
	if Time.get_ticks_msec() < _lockout_until_msec:
		return
	var reason: String = can_interact()
	if reason != "":
		AccountManager.notify_blocked(reason)
		return
	interact()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_inside or not event.is_action_pressed(&"interact"):
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.controls_locked:
		return
	get_viewport().set_input_as_handled()
	try_interact()


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.controls_locked:
		return
	if _player_inside:
		try_interact()
	elif not player.interact_walker.walk_to(self, get_stand_point(), try_interact):
		AccountManager.notify_blocked("Move closer")


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_inside = true


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_inside = false
