class_name PlayerClimbState
extends PlayerState
## Ladder/rope climbing. One-way platforms are ignored while climbing;
## solid world collision stays active.

const TOP_EXIT_LIFT: float = 0.5


func enter(_previous_state: StringName) -> void:
	var ladder: Ladder = player.active_ladder
	player.velocity = Vector2.ZERO
	player.set_climbing(true)
	player.active_ladder = ladder
	player.air_jumps_remaining = player.max_air_jumps
	if ladder != null:
		player.global_position.x = ladder.global_position.x
		# Grabbing from the top: step down onto the ladder.
		if player.global_position.y <= ladder.get_top_y() + Player.LADDER_TOP_GRAB_TOLERANCE:
			player.global_position.y = ladder.get_top_y() + Player.LADDER_TOP_GRAB_TOLERANCE + 2.0


func exit() -> void:
	player.set_climbing(false)


func physics_update(_delta: float) -> void:
	var ladder: Ladder = player.active_ladder
	if ladder == null or not is_instance_valid(ladder):
		request(FALL)
		return

	if player.consume_jump_buffer():
		var input_x: float = player.get_input_x()
		if input_x != 0.0:
			player.jump_off_ladder(input_x)
			request(JUMP)
			return

	var input_y: float = player.get_input_y()
	player.velocity = Vector2(0.0, input_y * player.climb_speed)
	player.move()
	player.visuals.set_climb_motion(input_y != 0.0)

	var feet_y: float = player.global_position.y
	if feet_y <= ladder.get_top_y():
		# Reached the top: pop onto the upper platform.
		player.global_position.y = ladder.get_top_y() - TOP_EXIT_LIFT
		player.velocity = Vector2.ZERO
		request(IDLE)
		return
	if feet_y >= ladder.get_bottom_y() or (input_y > 0.0 and player.is_on_floor()):
		player.global_position.y = minf(feet_y, ladder.get_bottom_y())
		player.velocity = Vector2.ZERO
		request(IDLE)
