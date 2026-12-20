class_name GatherNode
extends Area2D
## Safe-platform gathering node (monster-free sanctuary ledge). Harvesting is run
## by PlayerGatherState (hold Interact, or Auto Gather Mode); this node exposes
## where to stand and shows harvest progress. Yields come from GatherTable.

const GROUP: StringName = &"gather_nodes"
## Stand within this offset of the node's base to harvest it.
const STAND_RANGE_X: float = 90.0
const STAND_RANGE_Y: float = 40.0

@export var node_id: StringName = &"node_z1_sunpetal"
@export var display_name: String = "Gather Node"

@onready var visuals: GatherNodeVisuals = $Visuals


func _ready() -> void:
	add_to_group(GROUP)
	visuals.set_display_name(display_name)
	input_pickable = true
	input_event.connect(_on_input_event)


## Left click (touch taps arrive as emulated mouse clicks) toggles gathering when
## the player stands in range. Only mouse events are handled, so a tap never
## toggles twice.
func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.combat == null:
		return
	if is_in_range(player.global_position):
		player.input.press_once(&"interact")
	elif not player.interact_walker.walk_to(self, get_stand_point(), _press_interact_for.bind(player)):
		AccountManager.notify_blocked("Move closer to gather")


func _press_interact_for(player: Player) -> void:
	if is_instance_valid(player) and is_in_range(player.global_position):
		player.input.press_once(&"interact")


## True when a character standing at `world_position` (feet) can harvest this node.
func is_in_range(world_position: Vector2) -> bool:
	return absf(world_position.x - global_position.x) <= STAND_RANGE_X and absf(world_position.y - global_position.y) <= STAND_RANGE_Y


## Feet position to walk to (the node's base).
func get_stand_point() -> Vector2:
	return global_position


func set_harvest_progress(ratio: float) -> void:
	visuals.set_progress(ratio)


func play_harvest() -> void:
	visuals.play_tick()
