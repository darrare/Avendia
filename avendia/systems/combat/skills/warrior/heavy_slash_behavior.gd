class_name HeavySlashBehavior
extends SkillBehavior
## Warrior basic: 140x90 frontal arc, every 3rd swing cleaves 180x110 for 135%.
## Generates Rage on hit (+12, +18 on Crit/Mega-Crit). Mid-air keeps momentum.

var _combo: int = 0
var _last_swing_msec: int = -100000


func on_begin() -> void:
	var now: int = Time.get_ticks_msec()
	if float(now - _last_swing_msec) / 1000.0 > get_param(&"combo_reset_time", 1.5):
		_combo = 0
	_last_swing_msec = now
	_combo += 1
	player.visuals.play_attack(true, _lock)


func on_strike() -> void:
	var size: Vector2 = skill.hitbox_size
	var offset: Vector2 = skill.hitbox_offset
	var coeff: float = skill.damage_coeff
	var cleave_every: int = maxi(1, roundi(get_param(&"cleave_every", 3.0)))
	if _combo % cleave_every == 0:
		size = Vector2(get_param(&"cleave_width", 180.0), get_param(&"cleave_height", 110.0))
		offset.x += (size.x - skill.hitbox_size.x) * 0.5
		coeff = get_param(&"cleave_coeff", 1.35)
	var hits: Array[HitData] = strike_offset(offset, size, coeff)
	if hits.is_empty():
		return
	var gain: float = skill.resource_delta
	for hit: HitData in hits:
		if hit.is_crit():
			gain += get_param(&"crit_bonus_resource", 6.0)
			break
	get_combat().gain_resource(gain)
