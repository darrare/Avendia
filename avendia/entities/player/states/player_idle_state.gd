class_name PlayerIdleState
extends PlayerState


func physics_update(delta: float) -> void:
	if handle_ground_actions():
		return
	player.apply_gravity(delta)
	player.apply_ground_movement(delta, 0.0)
	player.move()
	if not player.is_on_floor():
		request(FALL)
		return
	if player.get_input_x() != 0.0:
		request(RUN)
