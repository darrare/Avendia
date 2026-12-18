class_name IronTempestBehavior
extends SkillBehavior
## Warrior Skill 3: 200x110 centred spin, 4 ticks of 75% over 1.2 s. No animation
## lock: the player keeps 85% move speed and full jump / drop-through control.
## Modifiers:
## - Vortex Blade (VORTEX_BLADE): every tick pulls non-boss enemies within 260 px
##   toward the player.
## - Blade Wall (BLADE_WALL): +30% multiplicative DR and reflects 50% of mitigated
##   damage to the attacker while spinning.

const VORTEX: StringName = &"VORTEX_BLADE"
const BLADE_WALL: StringName = &"BLADE_WALL"

var _channel_time: float = 0.0
var _ticks_done: int = 0


func is_channeling() -> bool:
	return true


func on_begin() -> void:
	_channel_time = 0.0
	_ticks_done = 0
	var duration: float = get_param(&"duration", 1.2)
	var slow: Dictionary[StringName, float] = {StatIds.MOVE_SPEED: get_param(&"move_speed_pct", -0.15)}
	get_combat().add_buff(TimedBuff.create(&"buff_iron_tempest", "Iron Tempest", duration, slow))
	if has_tag(BLADE_WALL):
		var wall: Dictionary[StringName, float] = {
			StatIds.DAMAGE_REDUCTION: tag_param(BLADE_WALL, &"dr_pct", 0.3),
			StatIds.REFLECT_MITIGATED_PCT: tag_param(BLADE_WALL, &"reflect_pct", 0.5),
		}
		get_combat().add_buff(TimedBuff.create(&"buff_blade_wall", "Blade Wall", duration, wall))
	player.visuals.play_spin(duration)


func on_strike() -> void:
	_tick()


func tick_channel(delta: float) -> bool:
	_channel_time += delta
	var ticks: int = maxi(1, roundi(get_param(&"ticks", 4.0)))
	var duration: float = get_param(&"duration", 1.2)
	var interval: float = duration / float(ticks)
	while _ticks_done < ticks and _channel_time >= interval * float(_ticks_done):
		_tick()
	return _ticks_done >= ticks and _channel_time >= duration


func _tick() -> void:
	_ticks_done += 1
	strike_at(player.global_position + skill.hitbox_offset, skill.hitbox_size, skill.damage_coeff)
	if has_tag(VORTEX):
		_pull()


func _pull() -> void:
	var radius: float = tag_param(VORTEX, &"pull_radius", 260.0)
	var center: Vector2 = player.get_body_center()
	for hurtbox: Hurtbox in CombatQuery.hurtboxes_in_rect(player.get_world_2d(), center, Vector2(radius, radius) * 2.0):
		if hurtbox.is_boss or hurtbox.get_center().distance_to(center) > radius:
			continue
		var pull: HitData = HitData.new()
		pull.is_damaging = false
		pull.source_skill_id = skill.id
		pull.cast_id = cast_id
		pull.pull_to = center
		pull.pull_distance = tag_param(VORTEX, &"pull_distance", 60.0)
		deliver_hit(hurtbox, pull)
