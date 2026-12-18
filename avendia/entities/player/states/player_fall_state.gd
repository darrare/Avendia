class_name PlayerFallState
extends PlayerState
## Descending or walked off a ledge (coyote time still allows a ground jump).


func physics_update(delta: float) -> void:
	if handle_air_actions():
		return
	if update_airborne(delta):
		return
	if player.velocity.y < 0.0:
		request(JUMP)
