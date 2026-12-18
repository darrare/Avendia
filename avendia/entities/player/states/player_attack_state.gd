class_name PlayerAttackState
extends PlayerState
## Runs a locking skill (basic attack or active skill) until its SkillBehavior
## releases the player. Grounded casts root the player; airborne casts keep full
## horizontal momentum (movement is owned by the behavior). Zero-lock skills stay
## usable during the lock, and holding a skill chains straight into the next cast.

var _behavior: SkillBehavior


func enter(_previous_state: StringName) -> void:
	_behavior = skills.begin_queued_cast()


func exit() -> void:
	_behavior = null


func physics_update(delta: float) -> void:
	if _behavior == null:
		_leave()
		return
	skills.try_cast_from_input(player.is_on_floor(), true)
	if not _behavior.update(delta):
		return
	if skills.try_cast_from_input(player.is_on_floor()):
		_behavior = skills.begin_queued_cast()
		return
	_leave()


func _leave() -> void:
	if player.is_on_floor():
		request(RUN if player.get_input_x() != 0.0 else IDLE)
	else:
		request(JUMP if player.velocity.y < 0.0 else FALL)
