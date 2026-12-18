class_name PlayerJumpState
extends PlayerState
## Ascending (velocity.y < 0). Jump velocity is applied by whoever requests this state.


func physics_update(delta: float) -> void:
	if handle_air_actions():
		return
	if update_airborne(delta):
		return
	if player.velocity.y >= 0.0:
		request(FALL)
