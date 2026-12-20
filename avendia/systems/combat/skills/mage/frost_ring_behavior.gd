class_name FrostRingBehavior
extends SkillBehavior
## Mage Skill 3: 300x140 ring centred on the Mage (180% INT Magical) that Chills
## (50% Slow) for 2.5 s. Castable mid-air; halts downward fall for 0.25 s.
## Modifiers:
## - Glacial Spike (GLACIAL_SPIKE): 0.5 s later, a 120x260 ice spire rises from the
##   Mage's feet (hits platforms above) for 165% INT Magical.
## - Shatter Frost (SHATTER_FROST): +55% Crit Damage vs. Chilled / Frozen targets (applied by
##   PlayerCombatState.modify_outgoing_hit).
## - Flash Freeze (FLASH_FREEZE): non-boss enemies are Frozen solid for 1.5 s instead of slowed.

const SPIKE: StringName = &"GLACIAL_SPIKE"
const FREEZE: StringName = &"FLASH_FREEZE"


func on_begin() -> void:
	if not player.is_on_floor():
		player.suspend_gravity(get_param(&"fall_halt", 0.25))
	player.visuals.play_attack(false, _lock)


func on_strike() -> void:
	var freeze_seconds: float = tag_param(FREEZE, &"freeze_duration", 1.5) if has_tag(FREEZE) else 0.0
	strike_at(player.global_position + skill.hitbox_offset, skill.hitbox_size, skill.damage_coeff, 0.0,
		get_param(&"slow_pct", 0.5), get_param(&"slow_duration", 2.5), freeze_seconds)
	if has_tag(SPIKE):
		schedule(tag_param(SPIKE, &"delay", 0.5), _glacial_spike)


func _glacial_spike() -> void:
	var size: Vector2 = Vector2(tag_param(SPIKE, &"width", 120.0), tag_param(SPIKE, &"height", 260.0))
	strike_at(player.global_position - Vector2(0.0, size.y * 0.5), size, tag_param(SPIKE, &"coeff", 1.65))
