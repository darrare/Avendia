class_name PlayerRunState
extends PlayerState


func physics_update(delta: float) -> void:
	if handle_ground_actions():
		return
	var input_x: float = player.get_input_x()
	player.set_facing(input_x)
	player.apply_gravity(delta)
	player.apply_ground_movement(delta, input_x)
	player.move()
	if not player.is_on_floor():
		request(FALL)
		return
	if input_x == 0.0:
		request(IDLE)
