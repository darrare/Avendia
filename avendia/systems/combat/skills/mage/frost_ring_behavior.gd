class_name FrostRingBehavior
extends SkillBehavior
## Mage Skill 3: 300x140 ring centred on the Mage (180% INT Magical) that Chills
## (50% Slow) for 2.5 s. Castable mid-air; halts downward fall for 0.25 s.
## Modifiers:
## - Glacial Spike (GLACIAL_SPIKE): 0.5 s later, a 120x260 ice spire rises from the
##   Mage's feet (hits platforms above) for 165% INT Magical.
## - Cryo Ward (CRYO_WARD): +20% Damage Reduction and +20% Magic Res for 4 s.

const SPIKE: StringName = &"GLACIAL_SPIKE"
const WARD: StringName = &"CRYO_WARD"


func on_begin() -> void:
	if not player.is_on_floor():
		player.suspend_gravity(get_param(&"fall_halt", 0.25))
	player.visuals.play_attack(false, _lock)


func on_strike() -> void:
	strike_at(player.global_position + skill.hitbox_offset, skill.hitbox_size, skill.damage_coeff, 0.0,
		get_param(&"slow_pct", 0.5), get_param(&"slow_duration", 2.5))
	if has_tag(SPIKE):
		schedule(tag_param(SPIKE, &"delay", 0.5), _glacial_spike)
	if has_tag(WARD):
		var ward: Dictionary[StringName, float] = {
			StatIds.DAMAGE_REDUCTION: tag_param(WARD, &"dr_pct", 0.2),
			StatIds.MAGIC_RES_PCT: tag_param(WARD, &"magic_res_pct", 0.2),
		}
		get_combat().add_buff(TimedBuff.create(&"buff_cryo_ward", "Cryo Ward", tag_param(WARD, &"duration", 4.0), ward))


func _glacial_spike() -> void:
	var size: Vector2 = Vector2(tag_param(SPIKE, &"width", 120.0), tag_param(SPIKE, &"height", 260.0))
	strike_at(player.global_position - Vector2(0.0, size.y * 0.5), size, tag_param(SPIKE, &"coeff", 1.65))
