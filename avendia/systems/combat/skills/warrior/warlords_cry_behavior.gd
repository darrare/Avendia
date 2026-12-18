class_name WarlordsCryBehavior
extends SkillBehavior
## Warrior Skill 4: 420x240 aura burst (160%) + 25% Attack Speed and 15% Crit Damage
## for 6 s. Castable mid-air with zero animation lock.
## Modifiers:
## - Second Wind (SECOND_WIND): heals 18% Max HP, +2% Max HP Life on Hit for 6 s.
## - Berserk Roar (BERSERK_ROAR): costs 0 Rage (node param), instead generates
##   50 Rage and raises the Rage cap to 125 for 6 s.

const SECOND_WIND: StringName = &"SECOND_WIND"
const BERSERK: StringName = &"BERSERK_ROAR"


func on_strike() -> void:
	strike_at(player.global_position + skill.hitbox_offset, skill.hitbox_size, skill.damage_coeff)
	var duration: float = get_param(&"buff_duration", 6.0)
	var modifiers: Dictionary[StringName, float] = {
		StatIds.ATTACK_SPEED: get_param(&"attack_speed_pct", 0.25),
		StatIds.CRIT_DMG: get_param(&"crit_damage_pct", 0.15),
	}
	if has_tag(SECOND_WIND):
		modifiers[StatIds.LIFE_ON_HIT_PCT] = tag_param(SECOND_WIND, &"life_on_hit_pct", 0.02)
	if has_tag(BERSERK):
		modifiers[StatIds.MAX_RESOURCE] = tag_param(BERSERK, &"max_resource_bonus", 25.0)
	# The buff goes on first so Berserk Roar's Rage can fill the raised cap.
	get_combat().add_buff(TimedBuff.create(&"buff_warlords_cry", "Warlord's Cry", duration, modifiers))
	if has_tag(SECOND_WIND):
		get_combat().heal(roundi(float(get_combat().stats.max_hp) * tag_param(SECOND_WIND, &"heal_pct", 0.18)))
	if has_tag(BERSERK):
		get_combat().gain_resource(tag_param(BERSERK, &"rage_gain", 50.0))
	player.visuals.play_shout(skill.hud_color)
