class_name AetherSurgeBehavior
extends SkillBehavior
## Mage Skill 4: non-damaging 320x200 arcane pulse that pushes enemies back 120 px,
## then +300% Mana Regen (13.33/s baseline) and +15% Haste for 4 s.
## Modifiers:
## - Arcane Discharge (ARCANE_DISCHARGE): 10 Mana (node param); the pulse deals
##   200% INT Magical.
## - Leyline Focus (LEYLINE_FOCUS): +25% Magical Damage while the buff is active.

const DISCHARGE: StringName = &"ARCANE_DISCHARGE"
const LEYLINE: StringName = &"LEYLINE_FOCUS"


func on_strike() -> void:
	var center: Vector2 = player.global_position + skill.hitbox_offset
	if has_tag(DISCHARGE):
		strike_at(center, skill.hitbox_size, tag_param(DISCHARGE, &"coeff", 2.0), get_param(&"push_distance", 120.0))
	else:
		AreaFlash.spawn(player.get_parent(), center, skill.hitbox_size, skill.hud_color, 0.3)
		for hurtbox: Hurtbox in CombatQuery.hurtboxes_in_rect(player.get_world_2d(), center, skill.hitbox_size):
			var push: HitData = HitData.new()
			push.is_damaging = false
			push.source_skill_id = skill.id
			push.cast_id = cast_id
			push.knockback_direction = signf(hurtbox.get_center().x - center.x) if hurtbox.get_center().x != center.x else player.facing
			push.knockback = get_param(&"push_distance", 120.0)
			deliver_hit(hurtbox, push)
	var modifiers: Dictionary[StringName, float] = {
		StatIds.RESOURCE_GEN: get_param(&"regen_bonus_pct", 3.0),
		StatIds.HASTE: get_param(&"haste_pct", 0.15),
	}
	if has_tag(LEYLINE):
		modifiers[StatIds.MAGICAL_DMG_PCT] = tag_param(LEYLINE, &"magical_damage_pct", 0.25)
	get_combat().add_buff(TimedBuff.create(&"buff_aether_surge", "Aether Surge", get_param(&"buff_duration", 4.0), modifiers))
	player.visuals.play_shout(skill.hud_color)
