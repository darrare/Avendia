class_name PlayerStateMachine
extends Node
## Finite state machine for the Player. Child nodes are PlayerStates keyed by node name.

signal state_changed(previous: StringName, current: StringName)

@export var initial_state: PlayerState

var player: Player
var current_state: PlayerState
var _states: Dictionary[StringName, PlayerState] = {}


func _ready() -> void:
	player = owner as Player
	assert(player != null, "PlayerStateMachine must live inside the Player scene.")
	var skills: SkillController = player.get_node(^"SkillController") as SkillController
	for child: Node in get_children():
		var state: PlayerState = child as PlayerState
		if state == null:
			continue
		state.player = player
		state.skills = skills
		state.transition_requested.connect(transition_to)
		_states[StringName(child.name)] = state
	# Player's @onready references resolve after children; start once it is ready.
	player.ready.connect(_start, CONNECT_ONE_SHOT)


func _start() -> void:
	current_state = initial_state
	current_state.enter(&"")
	player.visuals.play_state(current_state.name)


func _physics_process(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func get_current_state_name() -> StringName:
	return current_state.name if current_state != null else &""


func transition_to(next_state_name: StringName) -> void:
	if not _states.has(next_state_name):
		push_error("PlayerStateMachine: unknown state '%s'" % next_state_name)
		return
	var next_state: PlayerState = _states[next_state_name]
	var previous_name: StringName = get_current_state_name()
	if current_state != null:
		current_state.exit()
	current_state = next_state
	current_state.enter(previous_name)
	player.visuals.play_state(current_state.name)
	state_changed.emit(previous_name, current_state.name)
