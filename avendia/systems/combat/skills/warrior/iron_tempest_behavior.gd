class_name IronTempestBehavior
extends SkillBehavior
## Warrior Skill 3: 200x110 centred spin, 4 ticks of 75% over 1.2 s. No animation
## lock: the player keeps 85% move speed and full jump / drop-through control.
## Modifiers:
## - Vortex Blade (VORTEX_BLADE): every tick pulls non-boss enemies within 260 px
##   toward the player.
## - Razor Gale (RAZOR_GALE): outward wind blades (280 px) every 0.4 s for 60% ATK.
## - Crimson Cyclone (CRIMSON_CYCLONE): +30% Crit Chance and +20% Move Speed while spinning.

const VORTEX: StringName = &"VORTEX_BLADE"
const GALE: StringName = &"RAZOR_GALE"
const CYCLONE: StringName = &"CRIMSON_CYCLONE"
## Razor Gale blade thickness (px; ASSUMPTION, the doc gives range only).
const GALE_BLADE_HEIGHT: float = 60.0

var _channel_time: float = 0.0
var _ticks_done: int = 0
var _gale_clock: float = 0.0


func is_channeling() -> bool:
	return true


func on_begin() -> void:
	_channel_time = 0.0
	_ticks_done = 0
	_gale_clock = 0.0
	var duration: float = get_param(&"duration", 1.2)
	var spin: Dictionary[StringName, float] = {StatIds.MOVE_SPEED: get_param(&"move_speed_pct", -0.15)}
	if has_tag(CYCLONE):
		spin[StatIds.MOVE_SPEED] += tag_param(CYCLONE, &"move_speed", 0.2)
		spin[StatIds.CRIT_CHANCE] = tag_param(CYCLONE, &"crit_chance", 0.3)
	get_combat().add_buff(TimedBuff.create(&"buff_iron_tempest", "Iron Tempest", duration, spin))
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
	if has_tag(GALE) and _channel_time < duration:
		_gale_clock += delta
		var gale_interval: float = maxf(0.05, tag_param(GALE, &"interval", 0.4))
		while _gale_clock >= gale_interval:
			_gale_clock -= gale_interval
			_fire_gale()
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


## Razor Gale: a wind blade flies out of both sides of the spin.
func _fire_gale() -> void:
	var length: float = tag_param(GALE, &"range", 280.0)
	var coeff: float = tag_param(GALE, &"coeff", 0.6)
	var center: Vector2 = player.get_body_center()
	for side: float in PackedFloat32Array([-1.0, 1.0]):
		strike_at(center + Vector2(side * length * 0.5, 0.0), Vector2(length, GALE_BLADE_HEIGHT), coeff)
