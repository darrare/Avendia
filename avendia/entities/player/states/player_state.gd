class_name PlayerState
extends Node
## Base class for Player states. Subclasses override enter/exit/physics_update
## and call request() to change state (then return immediately).

signal transition_requested(next_state: StringName)

const IDLE: StringName = &"Idle"
const RUN: StringName = &"Run"
const JUMP: StringName = &"Jump"
const FALL: StringName = &"Fall"
const CLIMB: StringName = &"Climb"
const ATTACK: StringName = &"Attack"
const GATHER: StringName = &"Gather"

var player: Player
var skills: SkillController


func enter(_previous_state: StringName) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func request(next_state: StringName) -> void:
	transition_requested.emit(next_state)


## Shared grounded decisions (Idle/Run). Returns true if a transition was requested.
func handle_ground_actions() -> bool:
	if skills.try_cast_from_input(true):
		request(ATTACK)
		return true
	if wants_to_gather():
		request(GATHER)
		return true
	if player.consume_jump_buffer():
		if player.input.is_held(&"move_down"):
			# Down + Jump: drop through one-way platforms; no-op on solid ground.
			if player.try_drop_through():
				request(FALL)
				return true
		else:
			player.do_ground_jump()
			request(JUMP)
			return true
	if player.input.is_held(&"move_up"):
		var ladder_up: Ladder = player.find_ladder_to_climb_up()
		if ladder_up != null:
			player.active_ladder = ladder_up
			request(CLIMB)
			return true
	elif player.input.is_held(&"move_down"):
		var ladder_down: Ladder = player.find_ladder_to_climb_down()
		if ladder_down != null:
			player.active_ladder = ladder_down
			request(CLIMB)
			return true
	return false


## Pressing Interact once (or clicking the node) while standing still in a gather
## node's range starts harvesting; it then repeats until cancelled.
func wants_to_gather() -> bool:
	if not player.input.is_just_pressed(&"interact"):
		return false
	return player.get_input_x() == 0.0 and player.jump_buffer_timer <= 0.0 and player.is_on_floor() and player.find_gather_node() != null


## Shared airborne decisions (Jump/Fall). Returns true if a transition was requested.
func handle_air_actions() -> bool:
	if skills.try_cast_from_input(false):
		request(ATTACK)
		return true
	if player.jump_buffer_timer > 0.0:
		if player.coyote_timer > 0.0 and not player.input.is_held(&"move_down"):
			player.consume_jump_buffer()
			player.do_ground_jump()
			request(JUMP)
			return true
		if player.air_jumps_remaining > 0:
			player.consume_jump_buffer()
			player.do_air_jump()
			request(JUMP)
			return true
	if player.input.is_held(&"move_up"):
		var ladder: Ladder = player.find_ladder_to_climb_up()
		if ladder != null:
			player.active_ladder = ladder
			request(CLIMB)
			return true
	return false


## Shared airborne physics. Returns true if the player landed and a transition was requested.
func update_airborne(delta: float) -> bool:
	var input_x: float = player.get_input_x()
	player.set_facing(input_x)
	player.apply_gravity(delta)
	player.apply_air_movement(delta, input_x)
	player.move()
	if player.is_on_floor():
		request(RUN if input_x != 0.0 else IDLE)
		return true
	return false
