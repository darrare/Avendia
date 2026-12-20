class_name SkillBehavior
extends RefCounted
## Runtime logic for one SkillDef (one instance per equipped slot, owned by SkillController).
##
## Locking skills (lock_duration > 0) run inside PlayerAttackState: begin() then update()
## every physics frame until it returns true. Instant skills (lock_duration == 0) call
## execute_instant() from any grounded/airborne state. Channelled skills additionally
## report is_channeling() and keep ticking through tick_channel().

var skill: SkillDef
var player: Player
## False when a basic attack was used without enough resource (fallback mode).
var paid_full_cost: bool = true
## Id of the current cast; stamped on every hit it produces (see HitData.cast_id).
var cast_id: int = 0

static var _next_cast_id: int = 0

var _elapsed: float = 0.0
var _lock: float = 0.0
var _strike_at: float = 0.0
var _struck: bool = false


func setup(new_skill: SkillDef, new_player: Player) -> void:
	skill = new_skill
	player = new_player


func get_combat() -> PlayerCombatState:
	return player.combat


# --- Skill tree --------------------------------------------------------------

## True while the active spec loadout unlocks `tag` (an allocated modifier node).
func has_tag(tag: StringName) -> bool:
	return get_combat().talents.has_tag(tag)


func tag_param(tag: StringName, key: StringName, default_value: float) -> float:
	return get_combat().talents.get_tag_param(tag, key, default_value)


## resource_delta after skill-tree overrides (negative = cost, positive = gain).
## Mage milestones (Overload / Cadence / Chrono-Alacrity) scale spell costs.
func get_resource_delta() -> float:
	var delta: float = get_combat().talents.get_resource_delta(skill)
	if delta < 0.0:
		return -get_combat().modify_spell_cost(skill.id, -delta)
	return delta


func get_cost() -> float:
	return maxf(0.0, -get_resource_delta())


func is_instant() -> bool:
	return skill.lock_duration <= 0.0


func can_use(on_floor: bool) -> bool:
	return on_floor or skill.usable_midair


func is_channeling() -> bool:
	return false


## Returns true once the channel has finished.
func tick_channel(_delta: float) -> bool:
	return true


## Lock after Attack/Cast Speed scaling.
func get_lock_duration() -> float:
	return CombatCalculator.scale_action_time(skill.lock_duration, get_combat().stats.attack_speed)


func begin(paid: bool) -> void:
	_start_new_cast()
	paid_full_cost = paid
	_elapsed = 0.0
	_struck = false
	_lock = get_lock_duration()
	_strike_at = skill.strike_time * (_lock / skill.lock_duration) if skill.lock_duration > 0.0 else 0.0
	on_begin()


## Returns true when the skill has finished and released the player.
func update(delta: float) -> bool:
	_elapsed += delta
	update_movement(delta)
	if not _struck and _elapsed >= _strike_at:
		_struck = true
		on_strike()
	return _struck and _elapsed >= _lock


func execute_instant(paid: bool) -> void:
	_start_new_cast()
	paid_full_cost = paid
	_elapsed = 0.0
	_lock = 0.0
	on_begin()
	_struck = true
	on_strike()


## Default: grounded casts root the player; airborne casts keep horizontal momentum.
func update_movement(delta: float) -> void:
	player.apply_gravity(delta)
	if player.is_on_floor():
		player.apply_ground_movement(delta, 0.0)
	player.move()


func on_begin() -> void:
	pass


func on_strike() -> void:
	pass


# --- Helpers for subclasses ---------------------------------------------------------

## Per-target damage multiplier hook (e.g. First Strike's bonus vs. targets above 80% HP).
func get_target_multiplier(_hurtbox: Hurtbox) -> float:
	return 1.0


## Every skill hit goes through here: delivers it, then lets the combat state react
## (combat activity, Life on Hit).
func deliver_hit(hurtbox: Hurtbox, hit: HitData) -> void:
	var combat: PlayerCombatState = get_combat()
	combat.modify_outgoing_hit(hit, hurtbox)
	hurtbox.receive_hit(hit)
	combat.on_hit_dealt(hit)
	if hit.bleed_total > 0.0 and hit.is_damaging and hurtbox.is_active():
		BleedEffect.start(player.get_parent(), combat, hurtbox, hit.bleed_total, combat.talents.get_tag_param(PlayerCombatState.MILE_CARNAGE, &"bleed_duration", 8.0), hit.damage_type)


func make_hit(damage_coeff: float, extra_multiplier: float = 1.0) -> HitData:
	var hit: HitData = get_combat().roll_hit(damage_coeff, skill.damage_type, extra_multiplier)
	hit.source_skill_id = skill.id
	hit.cast_id = cast_id
	hit.stack_numbers = skill.stack_damage_numbers
	hit.knockback_direction = player.facing
	return hit


## Strikes every hurtbox in a world-space rect. Returns the hits delivered.
## `freeze_duration` > 0 freezes non-boss targets solid (Flash Freeze) instead of slowing them.
func strike_at(center: Vector2, size: Vector2, damage_coeff: float, knockback: float = 0.0, slow_percent: float = 0.0, slow_duration: float = 0.0, freeze_duration: float = 0.0, periodic: bool = false) -> Array[HitData]:
	# AoE Radius gear affix enlarges every area strike.
	size *= 1.0 + get_combat().modifiers.get_value(StatIds.AOE_RADIUS)
	AreaFlash.spawn(player.get_parent(), center, size, skill.hud_color)
	var delivered: Array[HitData] = []
	for hurtbox: Hurtbox in CombatQuery.hurtboxes_in_rect(player.get_world_2d(), center, size):
		var hit: HitData = make_hit(damage_coeff, get_target_multiplier(hurtbox))
		hit.knockback = knockback
		hit.slow_percent = slow_percent
		hit.slow_duration = slow_duration
		hit.is_periodic = periodic
		if freeze_duration > 0.0 and not hurtbox.is_boss:
			hit.freeze_duration = freeze_duration
			hit.slow_duration = 0.0
		deliver_hit(hurtbox, hit)
		delivered.append(hit)
	return delivered


## strike_at() using an offset from the feet mirrored by facing.
func strike_offset(offset: Vector2, size: Vector2, damage_coeff: float, knockback: float = 0.0, slow_percent: float = 0.0, slow_duration: float = 0.0) -> Array[HitData]:
	return strike_at(player.get_facing_point(offset), size, damage_coeff, knockback, slow_percent, slow_duration)


## First solid / one-way floor below `point` (within `max_drop` px); `point` itself if none.
func find_ground_below(point: Vector2, max_drop: float = 320.0) -> Vector2:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(point, point + Vector2(0.0, max_drop),
		PhysicsLayers.BIT_WORLD_SOLID | PhysicsLayers.BIT_ONE_WAY_PLATFORM)
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return point
	var position: Variant = hit.get("position", point)
	return position if position is Vector2 else point


## Spawns a lingering ground zone whose ticks deal `coeff_per_tick` ATK (periodic, no Bleed).
func spawn_ground_zone(feet_point: Vector2, size: Vector2, duration: float, interval: float, coeff_per_tick: float, color: Color) -> void:
	var center: Vector2 = feet_point - Vector2(0.0, size.y * 0.5)
	GroundHazard.spawn(player.get_parent(), center, size, duration, interval, _on_zone_tick.bind(coeff_per_tick), color)


func _on_zone_tick(center: Vector2, size: Vector2, coeff: float) -> void:
	if player == null or not is_instance_valid(player) or player.combat == null:
		return
	for hurtbox: Hurtbox in CombatQuery.hurtboxes_in_rect(player.get_world_2d(), center, size):
		var hit: HitData = make_hit(coeff)
		hit.stack_numbers = false  # damage over time: every tick at the base point
		hit.is_periodic = true
		deliver_hit(hurtbox, hit)


func get_param(key: StringName, default_value: float) -> float:
	return skill.get_param(key, default_value)


## `slope`: vertical px per horizontal px (angled shots, e.g. Twin Comets).
func spawn_projectile(scene: PackedScene, projectile_speed: float, max_distance: float, target: Hurtbox = null, curve: float = 0.0, slope: float = 0.0) -> PlayerProjectile:
	var projectile: PlayerProjectile = scene.instantiate() as PlayerProjectile
	projectile.configure(player.facing, projectile_speed, max_distance, target, curve, slope)
	projectile.position = player.projectile_origin.global_position
	projectile.cast_id = cast_id
	player.get_parent().add_child(projectile)
	projectile.impacted.connect(_handle_projectile_impact)
	return projectile


## Runs `callback` after `delay` seconds as part of the current cast (its hits keep
## this cast id, e.g. Glacial Spike's follow-up). Skipped if the player is gone.
func schedule(delay: float, callback: Callable) -> void:
	var cast: int = cast_id
	var timer: SceneTreeTimer = player.get_tree().create_timer(delay, false, true)
	timer.timeout.connect(func() -> void:
		if player == null or not is_instance_valid(player) or player.combat == null:
			return
		var current_cast: int = cast_id
		cast_id = cast
		callback.call()
		cast_id = current_cast)


func _start_new_cast() -> void:
	_next_cast_id += 1
	cast_id = _next_cast_id
	get_combat().on_cast_id_assigned(cast_id)


## Hits from a projectile belong to the cast that fired it, even if the skill has
## been cast again while it was in flight.
func _handle_projectile_impact(projectile: PlayerProjectile, hurtbox: Hurtbox) -> void:
	var current_cast: int = cast_id
	cast_id = projectile.cast_id
	_on_projectile_impacted(projectile, hurtbox)
	cast_id = current_cast


## Override in projectile skills.
func _on_projectile_impacted(_projectile: PlayerProjectile, _hurtbox: Hurtbox) -> void:
	pass
