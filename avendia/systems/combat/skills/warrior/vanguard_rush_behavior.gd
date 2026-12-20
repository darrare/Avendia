class_name VanguardRushBehavior
extends SkillBehavior
## Warrior Skill 2: 360 px horizontal dash (96 px tall). Passes through enemies,
## stops at solid walls, ignores gravity (crosses small gaps). 145% to everything
## passed through + 20% Damage Reduction for 1.5 s. Generates +15 Rage on cast.
## Modifiers:
## - Skybreaker Leap (SKYBREAKER_LEAP): holding Up leaps diagonally (320 px up,
##   220 px forward) through one-way platforms.
## - Relentless March (RELENTLESS_MARCH): 2 charges and +8 Rage (node params),
##   +25% Move Speed for 2 s after dashing.
## - Impaling Charge (IMPALING_CHARGE): drags non-boss enemies along the dash and slams
##   them at the endpoint for +55% ATK bonus damage.

const SKYBREAKER: StringName = &"SKYBREAKER_LEAP"
const MARCH: StringName = &"RELENTLESS_MARCH"
const IMPALE: StringName = &"IMPALING_CHARGE"

var _velocity: Vector2 = Vector2.ZERO
var _start: Vector2 = Vector2.ZERO
var _leaping: bool = false
var _already_hit: Array[Hurtbox] = []
var _dragged: Array[Hurtbox] = []


## The dash itself is a fixed-time movement, not scaled by Attack Speed.
func get_lock_duration() -> float:
	if _wants_leap():
		return tag_param(SKYBREAKER, &"leap_duration", 0.24)
	return get_param(&"dash_duration", 0.18)


func on_begin() -> void:
	var direction: float = player.facing
	_leaping = _wants_leap()
	if _leaping:
		var travel: Vector2 = Vector2(direction * tag_param(SKYBREAKER, &"leap_forward", 220.0), -tag_param(SKYBREAKER, &"leap_up", 320.0))
		_velocity = travel / maxf(_lock, 0.01)
		player.pass_through_one_way(_lock + 0.05)
	else:
		_velocity = Vector2(direction * get_param(&"dash_distance", 360.0) / maxf(_lock, 0.01), 0.0)
	_start = player.global_position
	_already_hit.clear()
	_dragged.clear()
	var dr: Dictionary[StringName, float] = {StatIds.DAMAGE_REDUCTION: get_param(&"dr_pct", 0.2)}
	get_combat().add_buff(TimedBuff.create(&"buff_vanguard_rush", "Vanguard Rush", get_param(&"dr_duration", 1.5), dr))
	player.visuals.play_dash()


func update(delta: float) -> bool:
	_elapsed += delta
	var previous: Vector2 = player.global_position
	player.velocity = _velocity
	player.move()
	_sweep(previous, player.global_position)
	_drag_along()
	var blocked: bool = player.is_on_wall() or (_leaping and player.is_on_ceiling())
	if blocked or _elapsed >= _lock:
		_finish()
		return true
	return false


func _finish() -> void:
	_slam_dragged()
	var travel: Vector2 = player.global_position - _start
	var center: Vector2 = (_start + player.global_position) * 0.5 + Vector2(0.0, skill.hitbox_offset.y)
	AreaFlash.spawn(player.get_parent(), center, Vector2(absf(travel.x) + 48.0, absf(travel.y) + skill.hitbox_size.y), skill.hud_color, 0.25)
	if _leaping:
		player.velocity = Vector2(signf(_velocity.x) * player.get_run_speed() * 0.6, 0.0)
	else:
		player.velocity.x = signf(_velocity.x) * player.get_run_speed()
	if has_tag(MARCH):
		var haste: Dictionary[StringName, float] = {StatIds.MOVE_SPEED: tag_param(MARCH, &"move_speed_pct", 0.25)}
		get_combat().add_buff(TimedBuff.create(&"buff_relentless_march", "Relentless March", tag_param(MARCH, &"move_speed_duration", 2.0), haste))


func _wants_leap() -> bool:
	return has_tag(SKYBREAKER) and player.get_input_y() < -0.5


func _sweep(from: Vector2, to: Vector2) -> void:
	var center: Vector2 = (from + to) * 0.5 + Vector2(0.0, skill.hitbox_offset.y)
	var size: Vector2 = Vector2(absf(to.x - from.x) + 48.0, absf(to.y - from.y) + skill.hitbox_size.y)
	for hurtbox: Hurtbox in CombatQuery.hurtboxes_in_rect(player.get_world_2d(), center, size):
		if _already_hit.has(hurtbox):
			continue
		_already_hit.append(hurtbox)
		deliver_hit(hurtbox, make_hit(skill.damage_coeff))
		if has_tag(IMPALE) and not hurtbox.is_boss:
			_dragged.append(hurtbox)


## Impaling Charge: every impaled enemy is pulled to the Warrior's current position.
func _drag_along() -> void:
	for hurtbox: Hurtbox in _dragged:
		_pull_to_player(hurtbox, absf(player.get_body_center().x - hurtbox.get_center().x))


func _pull_to_player(hurtbox: Hurtbox, distance: float) -> void:
	if not is_instance_valid(hurtbox) or not hurtbox.is_active() or distance < 1.0:
		return
	var pull: HitData = HitData.new()
	pull.is_damaging = false
	pull.source_skill_id = skill.id
	pull.cast_id = cast_id
	pull.pull_to = player.get_body_center()
	pull.pull_distance = distance
	pull.knockback_direction = player.facing
	hurtbox.receive_hit(pull)


## Impaling Charge: slam every dragged enemy at the endpoint for the bonus damage.
func _slam_dragged() -> void:
	for hurtbox: Hurtbox in _dragged:
		if not is_instance_valid(hurtbox) or not hurtbox.is_active():
			continue
		_pull_to_player(hurtbox, absf(player.get_body_center().x - hurtbox.get_center().x))
		deliver_hit(hurtbox, make_hit(tag_param(IMPALE, &"slam_coeff", 0.55)))
	_dragged.clear()
