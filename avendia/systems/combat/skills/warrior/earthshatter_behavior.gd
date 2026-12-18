class_name EarthshatterBehavior
extends SkillBehavior
## Warrior Skill 1: 220x100 frontal shockwave (210% + 35% knockback).
## Cast mid-air: fast-falls straight down at 1400 px/s and slams on landing.
## Modifiers:
## - Aftershock (TREMOR_GROUND): molten ground under the impact (220x40, 3 s,
##   45% STR/sec, no stacking numbers) and +40% air-slam size.
## - Guillotine (GUILLOTINE): no knockback; +65% damage to targets below 30% HP.

const TREMOR: StringName = &"TREMOR_GROUND"
const GUILLOTINE: StringName = &"GUILLOTINE"

const MAX_SLAM_TIME: float = 2.0

var _slamming: bool = false
var _landed_at: float = 0.0


func on_begin() -> void:
	_slamming = not player.is_on_floor()
	if _slamming:
		player.velocity = Vector2(0.0, get_param(&"fast_fall_speed", 1400.0))
	player.visuals.play_attack(true, _lock)


func update(delta: float) -> bool:
	if not _slamming:
		return super.update(delta)
	_elapsed += delta
	if not _struck:
		player.velocity = Vector2(0.0, get_param(&"fast_fall_speed", 1400.0))
		player.move()
		if player.is_on_floor() or _elapsed >= MAX_SLAM_TIME:
			_struck = true
			_landed_at = _elapsed
			on_strike()
		return false
	player.apply_gravity(delta)
	player.apply_ground_movement(delta, 0.0)
	player.move()
	return _elapsed - _landed_at >= get_param(&"slam_recovery", 0.18)


func on_strike() -> void:
	var offset: Vector2 = skill.hitbox_offset
	var size: Vector2 = skill.hitbox_size
	if _slamming:
		offset.x = 0.0  # landing slam is centred on the impact point
		player.visuals.play_attack(true, 0.25)
		if has_tag(TREMOR):
			size *= 1.0 + tag_param(TREMOR, &"air_slam_size_pct", 0.4)
	var knockback: float = 0.0 if has_tag(GUILLOTINE) else get_param(&"knockback", 0.35)
	strike_offset(offset, size, skill.damage_coeff, knockback)
	if has_tag(TREMOR):
		_spawn_molten_ground(player.get_facing_point(Vector2(offset.x, 0.0)))


func get_target_multiplier(hurtbox: Hurtbox) -> float:
	if has_tag(GUILLOTINE) and hurtbox.health_ratio < tag_param(GUILLOTINE, &"execute_threshold", 0.3):
		return 1.0 + tag_param(GUILLOTINE, &"execute_bonus", 0.65)
	return 1.0


func _spawn_molten_ground(feet_point: Vector2) -> void:
	var size: Vector2 = Vector2(tag_param(TREMOR, &"ground_width", 220.0), tag_param(TREMOR, &"ground_height", 40.0))
	var interval: float = tag_param(TREMOR, &"tick_interval", 0.5)
	var coeff_per_tick: float = tag_param(TREMOR, &"coeff_per_sec", 0.45) * interval
	var center: Vector2 = feet_point - Vector2(0.0, size.y * 0.5)
	GroundHazard.spawn(player.get_parent(), center, size, tag_param(TREMOR, &"duration", 3.0), interval,
		_on_molten_tick.bind(coeff_per_tick), Color(1.0, 0.42, 0.1))


func _on_molten_tick(center: Vector2, size: Vector2, coeff: float) -> void:
	if player == null or not is_instance_valid(player) or player.combat == null:
		return
	for hurtbox: Hurtbox in CombatQuery.hurtboxes_in_rect(player.get_world_2d(), center, size):
		var hit: HitData = make_hit(coeff)
		hit.stack_numbers = false  # damage over time: every tick at the base point
		deliver_hit(hurtbox, hit)
