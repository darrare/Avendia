class_name PhaseBlinkBehavior
extends SkillBehavior
## Mage Skill 2: instant 280 px teleport in the held direction (8-way, defaults to
## facing). Passes through one-way platforms and enemies, stops at solid walls.
## Leaves an arcane spark (105% INT Magical) at both origin and destination.
## Modifiers:
## - Rift Step (RIFT_STEP): 0 Mana (node param), +30% Haste for 2 s after blinking.
## - Warp Detonation (WARP_DETONATION): 22 Mana (node param); the destination spark
##   becomes a 220x220 explosion for 215% INT Magical.

const RIFT: StringName = &"RIFT_STEP"
const WARP: StringName = &"WARP_DETONATION"


func on_strike() -> void:
	var direction: Vector2 = Vector2(player.get_input_x(), player.get_input_y())
	if direction.length_squared() < 0.01:
		direction = Vector2(player.facing, 0.0)
	if direction.x != 0.0:
		player.set_facing(direction.x)
	strike_at(player.global_position + skill.hitbox_offset, skill.hitbox_size, skill.damage_coeff)
	player.blink(direction, get_param(&"blink_distance", 280.0))
	player.velocity.y = minf(player.velocity.y, 0.0)
	if has_tag(WARP):
		var size: Vector2 = Vector2.ONE * tag_param(WARP, &"explosion_size", 220.0)
		strike_at(player.global_position + skill.hitbox_offset, size, tag_param(WARP, &"coeff", 2.15))
	else:
		strike_at(player.global_position + skill.hitbox_offset, skill.hitbox_size, skill.damage_coeff)
	if has_tag(RIFT):
		var haste: Dictionary[StringName, float] = {StatIds.HASTE: tag_param(RIFT, &"haste_pct", 0.3)}
		get_combat().add_buff(TimedBuff.create(&"buff_rift_step", "Rift Step", tag_param(RIFT, &"duration", 2.0), haste))
	player.visuals.play_dash()
