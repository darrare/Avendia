class_name Player
extends CharacterBody2D
## Player body: owns physics primitives, input buffering and the live combat state.
## Movement decisions live in the PlayerState nodes under StateMachine; skills live
## in SkillController / SkillBehavior. Origin is at the feet.

signal character_changed
signal defeated
signal boss_fight_changed(active: bool)
## Harvesting started/stopped (PlayerGatherState).
signal gather_toggled(active: bool)

const DROP_THROUGH_OFFSET: float = 2.0
const DROP_THROUGH_DURATION: float = 0.15
const LADDER_TOP_GRAB_TOLERANCE: float = 8.0
const BODY_CENTER_OFFSET: Vector2 = Vector2(0.0, -45.0)

@export_group("Run")
@export var run_speed: float = 430.0
@export var ground_acceleration: float = 5200.0
@export var ground_friction: float = 6400.0
@export var air_acceleration: float = 1500.0
@export var air_drag: float = 650.0

@export_group("Jump")
## Tuned for tight MapleStory arcs: high gravity, ~1x player height (≈105 px) jumps,
## apex in ~0.22 s and a fast terminal fall.
@export var gravity: float = 4400.0
@export var max_fall_speed: float = 2100.0
@export var jump_velocity: float = 960.0
## Vertical double jump (Up held): ≈92 px extra lift.
@export var double_jump_velocity: float = 900.0
@export var flash_jump_speed: float = 950.0
## Flash jump: small upward bump (≈36-65 px) with a long horizontal burst.
@export var flash_jump_lift: float = 560.0
@export var max_air_jumps: int = 1
@export var coyote_time: float = 0.08
@export var jump_buffer_time: float = 0.1

@export_group("Climb")
@export var climb_speed: float = 280.0
@export var ladder_jump_off_speed: float = 360.0
@export var ladder_jump_off_lift: float = 640.0
@export var ladder_regrab_cooldown: float = 0.3

var facing: float = 1.0
var air_jumps_remaining: int = 0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var drop_through_timer: float = 0.0
var ladder_regrab_timer: float = 0.0
var standing_on_one_way: bool = false
var is_climbing: bool = false
var active_ladder: Ladder = null
var gravity_suspend_timer: float = 0.0
## True while an active boss fight is running: free respecs and spec-loadout swaps
## are locked (MASTER_SPEC §3). World state, so it survives character swaps.
var boss_fight_active: bool = false
## True while in the Gather state (toggle-gathering).
var gathering: bool = false
## Node id being harvested (valid while `gathering`; read by the AutoController).
var current_gather_node_id: StringName = &""

## Every movement/skill/interact read goes through this so the Auto-AI can drive
## the same states and skills as a human (see PlayerInput).
var input: PlayerInput = PlayerInput.new()
## While true (death popup) the character ignores all movement, skill and interact input.
var controls_locked: bool = false:
	set(value):
		controls_locked = value
		input.locked = value
		if value:
			input.clear_virtual()

## Assigned by setup_character(). Null until a character is loaded.
var character: CharacterData
var class_def: ClassJobDef
var combat: PlayerCombatState
## Click/tap-to-interact walker (created in _ready).
var interact_walker: InteractWalker

@onready var visuals: PlayerVisuals = $Visuals
@onready var ladder_sensor: Area2D = $LadderSensor
@onready var projectile_origin: Marker2D = $ProjectileOrigin
@onready var camera: Camera2D = $Camera2D
@onready var auto_controller: AutoController = $AutoController


func _ready() -> void:
	add_to_group(&"player")
	interact_walker = InteractWalker.new()
	interact_walker.name = "InteractWalker"
	add_child(interact_walker)
	air_jumps_remaining = max_air_jumps
	set_facing(facing)


## Runs before the StateMachine child each physics frame (parent-first order).
func _physics_process(delta: float) -> void:
	if input.is_just_pressed(&"jump"):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
	ladder_regrab_timer = maxf(0.0, ladder_regrab_timer - delta)
	gravity_suspend_timer = maxf(0.0, gravity_suspend_timer - delta)
	if drop_through_timer > 0.0:
		drop_through_timer -= delta
		if drop_through_timer <= 0.0:
			_refresh_one_way_mask()
	if combat != null:
		combat.tick(delta)


# --- Character -------------------------------------------------------------

## Loads a roster character: rebuilds combat state, visuals and (via signal) skills.
func setup_character(new_character: CharacterData, new_class_def: ClassJobDef) -> void:
	if combat != null:
		combat.defeated.disconnect(_on_combat_defeated)
		combat.shockwave_requested.disconnect(_on_shockwave_requested)
	character = new_character
	class_def = new_class_def
	combat = PlayerCombatState.new(character, class_def)
	combat.defeated.connect(_on_combat_defeated)
	combat.shockwave_requested.connect(_on_shockwave_requested)
	visuals.apply_class_style(class_def.hud_color, class_def.primary_damage_stat == StatIds.INT)
	character_changed.emit()


## Incoming damage through the universal formula. Returns the final amount.
## `attacker` (optional) receives reflected damage (Blade Wall).
func take_damage(raw_damage: float, damage_type: StringName, attacker: Hurtbox = null) -> int:
	if combat == null:
		return 0
	var amount: int = combat.take_damage(raw_damage, damage_type)
	if amount > 0:
		var hit: HitData = HitData.new()
		hit.amount = amount
		FloatingNumber.spawn(get_parent(), global_position + Vector2(0.0, -130.0), hit, true)
		visuals.play_hurt()
	var reflected: float = combat.get_reflected_damage(raw_damage, amount)
	if reflected >= 1.0 and attacker != null and is_instance_valid(attacker) and attacker.is_active():
		var reflect_hit: HitData = HitData.new()
		reflect_hit.raw_amount = reflected
		reflect_hit.damage_type = damage_type
		reflect_hit.knockback_direction = signf(attacker.get_center().x - global_position.x)
		attacker.receive_hit(reflect_hit)
	return amount


## Seismic Overdrive legendary: a physical shockwave centred on the player.
func _on_shockwave_requested(size: Vector2, damage_coeff: float) -> void:
	var center: Vector2 = global_position + Vector2(0.0, -size.y * 0.5)
	AreaFlash.spawn(get_parent(), center, size, Color(1.0, 0.55, 0.2, 0.55))
	for hurtbox: Hurtbox in CombatQuery.hurtboxes_in_rect(get_world_2d(), center, size):
		var hit: HitData = combat.roll_hit(damage_coeff, StatIds.PHYSICAL)
		hit.source_skill_id = &"leg_war_rage_dump"
		hit.knockback_direction = signf(hurtbox.get_center().x - global_position.x) if hurtbox.get_center().x != global_position.x else facing
		combat.modify_outgoing_hit(hit, hurtbox)
		hurtbox.receive_hit(hit)
		combat.on_hit_dealt(hit)


## Jump Height gear affix: height scales with velocity squared.
func get_jump_scale() -> float:
	var bonus: float = combat.modifiers.get_value(StatIds.JUMP_HEIGHT) if combat != null else 0.0
	return sqrt(maxf(0.1, 1.0 + bonus))


func set_boss_fight_active(active: bool) -> void:
	if boss_fight_active == active:
		return
	boss_fight_active = active
	boss_fight_changed.emit(active)


## Ignore one-way platforms for `duration` seconds (upward leaps, downward blinks).
func pass_through_one_way(duration: float) -> void:
	drop_through_timer = maxf(drop_through_timer, duration)
	_refresh_one_way_mask()


func _on_combat_defeated() -> void:
	defeated.emit()


# --- Input -----------------------------------------------------------------

func get_input_x() -> float:
	return input.get_axis_x()


func get_input_y() -> float:
	return input.get_axis_y()


func consume_jump_buffer() -> bool:
	if jump_buffer_timer > 0.0:
		jump_buffer_timer = 0.0
		return true
	return false


# --- Movement primitives ------------------------------------------------

func set_facing(direction: float) -> void:
	if direction == 0.0:
		return
	facing = signf(direction)
	visuals.set_facing(facing)
	projectile_origin.position.x = absf(projectile_origin.position.x) * facing


## World point for an offset relative to the feet, mirrored by facing.
func get_facing_point(offset: Vector2) -> Vector2:
	return global_position + Vector2(offset.x * facing, offset.y)


func get_body_center() -> Vector2:
	return global_position + BODY_CENTER_OFFSET


## Run speed after Move Speed % (buffs, Boots affixes later).
func get_run_speed() -> float:
	return run_speed * (combat.stats.move_speed_mult if combat != null else 1.0)


## Pauses gravity (Frost Ring "halts downward fall").
func suspend_gravity(duration: float) -> void:
	gravity_suspend_timer = maxf(gravity_suspend_timer, duration)
	velocity.y = minf(velocity.y, 0.0)


func apply_gravity(delta: float) -> void:
	if gravity_suspend_timer > 0.0:
		velocity.y = minf(velocity.y, 0.0)
		return
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func apply_ground_movement(delta: float, input_x: float) -> void:
	if input_x == 0.0:
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	else:
		velocity.x = move_toward(velocity.x, input_x * get_run_speed(), ground_acceleration * delta)


## MapleStory-like air control: momentum is preserved, steering is limited.
func apply_air_movement(delta: float, input_x: float) -> void:
	var speed: float = get_run_speed()
	var target: float = input_x * speed
	if input_x == 0.0:
		velocity.x = move_toward(velocity.x, 0.0, air_drag * delta)
	elif absf(velocity.x) > speed and signf(velocity.x) == signf(input_x):
		velocity.x = move_toward(velocity.x, target, air_drag * delta)
	else:
		velocity.x = move_toward(velocity.x, target, air_acceleration * delta)


## move_and_slide wrapper that also tracks floor type, coyote time and air-jump refresh.
func move() -> void:
	move_and_slide()
	standing_on_one_way = false
	if is_on_floor():
		coyote_timer = coyote_time
		air_jumps_remaining = max_air_jumps
		for i: int in get_slide_collision_count():
			var collision: KinematicCollision2D = get_slide_collision(i)
			if collision.get_normal().dot(up_direction) < 0.7:
				continue
			var collider: CollisionObject2D = collision.get_collider() as CollisionObject2D
			if collider != null and collider.collision_layer & PhysicsLayers.BIT_ONE_WAY_PLATFORM:
				standing_on_one_way = true
	else:
		coyote_timer = maxf(0.0, coyote_timer - get_physics_process_delta_time())


## Held direction takes full run speed on take-off (no slow air ramp-up from a standstill).
func do_ground_jump() -> void:
	velocity.y = -jump_velocity * get_jump_scale()
	coyote_timer = 0.0
	var input_x: float = get_input_x()
	if input_x != 0.0:
		set_facing(input_x)
		if absf(velocity.x) < get_run_speed() or signf(velocity.x) != signf(input_x):
			velocity.x = input_x * get_run_speed()


## Up held -> vertical double jump; otherwise a horizontal flash jump.
## Both snap horizontal velocity to the held direction instantly (no air steering lag).
func do_air_jump() -> void:
	air_jumps_remaining -= 1
	var input_x: float = get_input_x()
	if input_x != 0.0:
		set_facing(input_x)
	if input.is_held(&"move_up"):
		velocity.y = -double_jump_velocity * get_jump_scale()
		velocity.x = input_x * get_run_speed()
		visuals.play_air_jump(false)
		return
	velocity.x = facing * flash_jump_speed
	velocity.y = minf(velocity.y, 0.0) - flash_jump_lift
	velocity.y = maxf(velocity.y, -flash_jump_lift * 1.35)
	visuals.play_air_jump(true)


## Down + Jump on a one-way platform. Returns false on solid ground (no-op).
func try_drop_through() -> bool:
	if not standing_on_one_way:
		return false
	position.y += DROP_THROUGH_OFFSET
	drop_through_timer = DROP_THROUGH_DURATION
	coyote_timer = 0.0
	velocity.y = maxf(velocity.y, 0.0)
	standing_on_one_way = false
	_refresh_one_way_mask()
	return true


# --- Gathering -------------------------------------------------------------

## Nearest gather node whose stand range covers the player's feet.
func find_gather_node() -> GatherNode:
	var best: GatherNode = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(GatherNode.GROUP):
		var gather_node: GatherNode = node as GatherNode
		if gather_node == null or not gather_node.is_in_range(global_position):
			continue
		var distance: float = absf(gather_node.global_position.x - global_position.x)
		if distance < best_distance:
			best_distance = distance
			best = gather_node
	return best


# --- Ladders ---------------------------------------------------------------

func find_ladder() -> Ladder:
	if ladder_regrab_timer > 0.0:
		return null
	for area: Area2D in ladder_sensor.get_overlapping_areas():
		var ladder: Ladder = area as Ladder
		if ladder != null:
			return ladder
	return null


## Up from below/beside the ladder (ground or mid-air).
func find_ladder_to_climb_up() -> Ladder:
	var ladder: Ladder = find_ladder()
	if ladder != null and global_position.y > ladder.get_top_y() + LADDER_TOP_GRAB_TOLERANCE:
		return ladder
	return null


## Down while standing at the top of a ladder.
func find_ladder_to_climb_down() -> Ladder:
	var ladder: Ladder = find_ladder()
	if ladder != null and absf(global_position.y - ladder.get_top_y()) <= LADDER_TOP_GRAB_TOLERANCE:
		return ladder
	return null


func set_climbing(climbing: bool) -> void:
	is_climbing = climbing
	if not climbing:
		active_ladder = null
	_refresh_one_way_mask()


func jump_off_ladder(direction: float) -> void:
	set_facing(direction)
	velocity = Vector2(signf(direction) * ladder_jump_off_speed, -ladder_jump_off_lift)
	ladder_regrab_timer = ladder_regrab_cooldown


func _refresh_one_way_mask() -> void:
	var passthrough: bool = is_climbing or drop_through_timer > 0.0
	set_collision_mask_value(PhysicsLayers.ONE_WAY_PLATFORM, not passthrough)


# --- Skill movement primitives -------------------------------------------

## Instant teleport (Phase Blink). Passes through one-way platforms and enemies,
## stops at solid world geometry. Returns the distance actually travelled.
func blink(direction: Vector2, distance: float) -> float:
	var motion: Vector2 = direction.normalized() * distance
	var saved_mask: int = collision_mask
	collision_mask = PhysicsLayers.BIT_WORLD_SOLID
	var collision: KinematicCollision2D = move_and_collide(motion, true)
	collision_mask = saved_mask
	var travel: Vector2 = motion if collision == null else collision.get_travel()
	global_position += travel
	if direction.y > 0.0:
		# Blinking downward: don't snap back onto the one-way platform just crossed.
		pass_through_one_way(DROP_THROUGH_DURATION)
	return travel.length()


func set_camera_limits(bounds: Rect2i) -> void:
	camera.limit_left = bounds.position.x
	camera.limit_top = bounds.position.y
	camera.limit_right = bounds.end.x
	camera.limit_bottom = bounds.end.y
	camera.reset_smoothing()
