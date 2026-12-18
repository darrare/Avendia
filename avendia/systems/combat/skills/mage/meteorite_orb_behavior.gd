class_name MeteoriteOrbBehavior
extends SkillBehavior
## Mage Skill 1: 480 px projectile exploding into a 180x180 blast on impact
## (enemy, wall or max range) for 220% INT Magical. The blast ignores one-way
## platforms, so it hits across stacked thin platforms.
## Modifiers:
## - Twin Comets (TWIN_COMETS): 2 slightly angled orbs at 70% damage each.
## - Condensed Core (CONDENSED_CORE): 18 Mana (node param) and +40% orb speed.

const ORB_SCENE: PackedScene = preload("res://entities/player/projectiles/meteorite_orb.tscn")
const TWIN: StringName = &"TWIN_COMETS"
const CONDENSED: StringName = &"CONDENSED_CORE"


func on_begin() -> void:
	player.visuals.play_attack(false, _lock)


func on_strike() -> void:
	var speed: float = get_param(&"projectile_speed", 950.0)
	if has_tag(CONDENSED):
		speed *= 1.0 + tag_param(CONDENSED, &"speed_pct", 0.4)
	var orb_range: float = get_param(&"range", 480.0)
	if has_tag(TWIN):
		# Both orbs belong to this cast, so a target hit by both stacks its numbers.
		var slope: float = tan(deg_to_rad(tag_param(TWIN, &"spread_degrees", 6.0)))
		spawn_projectile(ORB_SCENE, speed, orb_range, null, 0.0, -slope)
		spawn_projectile(ORB_SCENE, speed, orb_range, null, 0.0, slope)
	else:
		spawn_projectile(ORB_SCENE, speed, orb_range)


func _on_projectile_impacted(projectile: PlayerProjectile, _hurtbox: Hurtbox) -> void:
	if player == null or not is_instance_valid(player):
		return
	var coeff: float = skill.damage_coeff
	if has_tag(TWIN):
		coeff *= tag_param(TWIN, &"damage_pct", 0.7)
	strike_at(projectile.global_position, skill.hitbox_size, coeff)
