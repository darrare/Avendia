class_name ArcaneBoltBehavior
extends SkillBehavior
## Mage basic: 520 px homing-arc missile (curves up to ±80 px toward the nearest
## target ahead) for 95% INT Magical, costing 1 Mana. With <1 Mana it falls back
## to a 50% staff tap.

const BOLT_SCENE: PackedScene = preload("res://entities/player/projectiles/arcane_bolt.tscn")


func on_begin() -> void:
	player.visuals.play_attack(not paid_full_cost, _lock)


func on_strike() -> void:
	if not paid_full_cost:
		var tap_size: Vector2 = Vector2(get_param(&"fallback_width", 110.0), get_param(&"fallback_height", 80.0))
		strike_offset(Vector2(20.0 + tap_size.x * 0.5, skill.hitbox_offset.y), tap_size, get_param(&"fallback_coeff", 0.5))
		return
	var bolt_range: float = skill.hitbox_size.x
	var curve: float = get_param(&"max_curve", 80.0)
	var origin: Vector2 = player.projectile_origin.global_position
	var search_center: Vector2 = origin + Vector2(player.facing * bolt_range * 0.5, 0.0)
	var search_size: Vector2 = Vector2(bolt_range, skill.hitbox_size.y + curve * 2.0 + 120.0)
	var target: Hurtbox = CombatQuery.nearest_hurtbox_ahead(player.get_world_2d(), search_center, search_size, origin, player.facing)
	spawn_projectile(BOLT_SCENE, get_param(&"projectile_speed", 1300.0), bolt_range, target, curve)


func _on_projectile_impacted(_projectile: PlayerProjectile, hurtbox: Hurtbox) -> void:
	if hurtbox == null or player == null or not is_instance_valid(player):
		return
	deliver_hit(hurtbox, make_hit(skill.damage_coeff))
