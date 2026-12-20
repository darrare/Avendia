class_name HeavySlashBehavior
extends SkillBehavior
## Warrior basic: 140x90 frontal arc, every 3rd swing cleaves 180x110 for 135%.
## Generates Rage on hit (+12, +18 on Crit/Mega-Crit). Mid-air keeps momentum.
## Relentless Momentum (milestone): every Nth swing also fires an instant 150% shockwave and
## shaves Vanguard Rush's cooldown.

const MOMENTUM: StringName = &"RELENTLESS_MOMENTUM"
const RUSH_SKILL_ID: StringName = &"skill_warrior_charge"
const SHOCKWAVE_SIZE: Vector2 = Vector2(300.0, 110.0)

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
	if has_tag(MOMENTUM) and _combo % maxi(1, roundi(tag_param(MOMENTUM, &"every_n_swings", 3.0))) == 0:
		strike_offset(Vector2(SHOCKWAVE_SIZE.x * 0.5 + 24.0, offset.y), SHOCKWAVE_SIZE, tag_param(MOMENTUM, &"shockwave_coeff", 1.5))
		get_combat().reduce_cooldown(RUSH_SKILL_ID, tag_param(MOMENTUM, &"rush_cooldown_cut", 2.5))
	if hits.is_empty():
		return
	var gain: float = skill.resource_delta
	for hit: HitData in hits:
		if hit.is_crit():
			gain += get_param(&"crit_bonus_resource", 6.0)
			break
	get_combat().gain_resource(gain)
