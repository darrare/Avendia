class_name BossBase
extends CharacterBody2D
## Boss framework (docs/Zones/zone_0.md §5, zone_1.md §4). Every boss is an EnemyDef with
## `is_boss` plus a telegraph -> strike -> recover attack loop and optional HP phases.
##
## Extension points for Phase 8 bosses (Suncrest Moth, Ironbark Goliath, Sylvanus):
##   - `_choose_attack()`     which attack id comes next (default: the def's first behavior)
##   - `_get_windup(id)` / `_get_telegraph_area(id)` / `_strike(id)`   the attack bodies
##   - `phase_thresholds`     HP ratios that open a new phase; `_on_phase_entered(index)`
##   - `tier`                 1..10; HP and ATK scale x2^(T-1) in 64-bit ints (`scale_for_tier`)
## Only DelayedSlam (the Zone 0 Guardian's single ground slam) is implemented here.

signal defeated(boss: BossBase)
signal phase_changed(phase_index: int)

const GROUP: StringName = &"bosses"
const GRAVITY: float = 2600.0
const ENGAGE_RANGE: float = 1100.0
const ATTACK_COOLDOWN: float = 1.6
const RECOVER_TIME: float = 0.9
const DESPAWN_DELAY: float = 0.6
## DelayedSlam: shockwave reach beyond the body, and how high above the ground it still hurts.
const SLAM_REACH: float = 170.0
const SLAM_HEIGHT: float = 90.0
const ATTACK_DELAYED_SLAM: StringName = &"DelayedSlam"

enum State { IDLE, CHASE, TELEGRAPH, RECOVER, DEAD }

@export var boss_id: StringName = &"boss_z0_elite"
## The boss never leaves this horizontal span (the arena).
@export var arena_left_x: float = 0.0
@export var arena_right_x: float = 3840.0
@export_range(1, 10) var tier: int = 1
## The boss engages once the player is this close (px, both axes).
@export var engage_range: float = ENGAGE_RANGE

## HP ratios (descending) that open phases 1, 2, ...; empty = single phase.
var phase_thresholds: Array[float] = []
var def: EnemyDef
var max_health: int = 1
var current_health: int = 1
var attack_power: int = 1
var phase_index: int = 0
var engaged: bool = false

var _state: State = State.IDLE
var _state_time: float = 0.0
var _attack_id: StringName = &""
var _attack_windup: float = 1.0
var _cooldown: float = 0.0
var _direction: float = -1.0
var _number_stack: DamageNumberStack = DamageNumberStack.new()

@onready var visuals: BossVisuals = $Visuals
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var number_anchor: Marker2D = $NumberAnchor
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D


## HP / ATK multiplier of boss tier `boss_tier`: 2^(T-1) as a shift, so Tier 10 stays an exact 64-bit int.
static func scale_for_tier(base_value: int, boss_tier: int) -> int:
	return base_value << (clampi(boss_tier, 1, 10) - 1)


func _ready() -> void:
	add_to_group(GROUP)
	var new_def: EnemyDef = MapCatalog.get_enemy(boss_id)
	if new_def == null:
		push_warning("BossBase: unknown boss '%s'" % boss_id)
		return
	setup(new_def, tier)


## Builds the boss from its def at `boss_tier` (also the hook the Phase 8 summon UI uses).
func setup(new_def: EnemyDef, boss_tier: int = 1) -> void:
	def = new_def
	tier = boss_tier
	max_health = scale_for_tier(def.max_hp, tier)
	current_health = max_health
	attack_power = scale_for_tier(def.atk, tier)
	var body: RectangleShape2D = RectangleShape2D.new()
	body.size = Vector2(def.body_size.x * 0.7, def.body_size.y)
	body_shape.shape = body
	body_shape.position = Vector2(0.0, -def.body_size.y * 0.5)
	var hurt: RectangleShape2D = RectangleShape2D.new()
	hurt.size = def.body_size + Vector2(20.0, 20.0)
	hurt_shape.shape = hurt
	hurt_shape.position = Vector2(0.0, -def.body_size.y * 0.5)
	number_anchor.position = Vector2(0.0, -def.body_size.y - 90.0)
	hurtbox.is_boss = true
	hurtbox.add_to_group(Hurtbox.ENEMY_GROUP)
	if not hurtbox.hit_received.is_connected(_on_hit_received):
		hurtbox.hit_received.connect(_on_hit_received)
	visuals.build_boss(def)
	visuals.set_health_ratio(1.0)
	reset_encounter()


func is_alive() -> bool:
	return _state != State.DEAD and def != null


## Back to full HP and idle; called when the player dies or leaves mid-fight.
func reset_encounter() -> void:
	if def == null:
		return
	current_health = max_health
	phase_index = 0
	_state = State.IDLE
	_cooldown = ATTACK_COOLDOWN
	hurtbox.health_ratio = 1.0
	visuals.set_health_ratio(1.0)
	visuals.hide_telegraph()
	_set_engaged(false)


func _exit_tree() -> void:
	_set_engaged(false)


func _physics_process(delta: float) -> void:
	if def == null or _state == State.DEAD:
		return
	_state_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	velocity.y = minf(velocity.y + GRAVITY * delta, 2000.0)
	var player: Player = _find_player()
	if not engaged and player != null and absf(player.global_position.x - global_position.x) <= engage_range \
			and absf(player.global_position.y - global_position.y) <= engage_range:
		_set_engaged(true)
		_state = State.CHASE
	var walk: float = 0.0
	match _state:
		State.CHASE:
			walk = _update_chase(player)
		State.TELEGRAPH:
			_update_telegraph()
		State.RECOVER:
			if _state_time >= RECOVER_TIME:
				_state = State.CHASE
	velocity.x = walk * def.move_speed
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left_x, arena_right_x)
	if walk != 0.0:
		visuals.set_facing(walk)


func _find_player() -> Player:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null or not player.visible or player.combat == null or player.controls_locked:
		return null
	return player


## Walks toward the player and starts an attack once in reach and off cooldown.
func _update_chase(player: Player) -> float:
	if player == null:
		return 0.0
	var dx: float = player.global_position.x - global_position.x
	_direction = signf(dx) if dx != 0.0 else _direction
	if _cooldown <= 0.0 and absf(dx) <= _get_attack_range():
		_begin_attack(_choose_attack())
		return 0.0
	return 0.0 if absf(dx) < def.body_size.x * 0.4 else _direction


func _begin_attack(attack_id: StringName) -> void:
	_attack_id = attack_id
	_attack_windup = _get_windup(attack_id)
	_state = State.TELEGRAPH
	_state_time = 0.0
	visuals.set_facing(_direction)


func _update_telegraph() -> void:
	var progress: float = _state_time / maxf(_attack_windup, 0.05)
	visuals.show_telegraph(_get_telegraph_area(_attack_id), progress)
	if progress >= 1.0:
		visuals.hide_telegraph()
		_strike(_attack_id)
		_cooldown = ATTACK_COOLDOWN
		_state = State.RECOVER
		_state_time = 0.0


# --- Attack hooks (override per boss) -----------------------------------------------

func _choose_attack() -> StringName:
	return def.behaviors[0] if not def.behaviors.is_empty() else ATTACK_DELAYED_SLAM


func _get_attack_range() -> float:
	return def.body_size.x * 0.5 + SLAM_REACH


## Seconds between the telegraph appearing and the hit landing.
func _get_windup(attack_id: StringName) -> float:
	var windup: float = 1.0
	if attack_id == ATTACK_DELAYED_SLAM:
		windup = def.behavior_params.get(&"slam_windup", 1.5)
	return windup


## Danger zone in this boss's local space (feet origin); the telegraph fills it over the windup.
func _get_telegraph_area(attack_id: StringName) -> Rect2:
	if attack_id == ATTACK_DELAYED_SLAM:
		var half_width: float = def.body_size.x * 0.5 + SLAM_REACH
		return Rect2(-half_width, -SLAM_HEIGHT, half_width * 2.0, SLAM_HEIGHT)
	return Rect2()


func _strike(attack_id: StringName) -> void:
	if attack_id != ATTACK_DELAYED_SLAM:
		return
	var area: Rect2 = _get_telegraph_area(attack_id)
	AreaFlash.spawn(get_parent(), global_position + area.get_center(), area.size, Color(1.0, 0.45, 0.2, 0.8), 0.35)
	var player: Player = _find_player()
	if player == null:
		return
	var offset: Vector2 = player.global_position - global_position
	# Feet above the shockwave (a jump) or outside its width are safe.
	if absf(offset.x) <= area.size.x * 0.5 and offset.y >= -SLAM_HEIGHT:
		player.take_damage(float(attack_power), StatIds.PHYSICAL, hurtbox)


# --- Phases & damage ------------------------------------------------------------------

func _on_phase_entered(_index: int) -> void:
	pass


func _on_hit_received(hit: HitData) -> void:
	if not is_alive():
		return
	if not hit.is_damaging:
		visuals.play_hit(hit.knockback_direction, false)
		return
	_set_engaged(true)
	if _state == State.IDLE:
		_state = State.CHASE
	var mitigation: float = def.magic_res_pct if hit.damage_type == StatIds.MAGICAL else def.armor_pct
	hit.amount = CombatCalculator.compute_incoming_damage(hit.raw_amount, mitigation, 0.0)
	current_health = maxi(0, current_health - hit.amount)
	_number_stack.spawn(get_parent(), number_anchor.global_position, hit)
	var ratio: float = float(current_health) / float(max_health)
	hurtbox.health_ratio = ratio
	visuals.set_health_ratio(ratio)
	visuals.play_hit(hit.knockback_direction, hit.is_crit())
	_update_phase(ratio)
	if current_health == 0:
		_defeat()


func _update_phase(ratio: float) -> void:
	var new_index: int = 0
	for threshold: float in phase_thresholds:
		if ratio <= threshold:
			new_index += 1
	if new_index > phase_index:
		phase_index = new_index
		_on_phase_entered(phase_index)
		phase_changed.emit(phase_index)


func _defeat() -> void:
	_state = State.DEAD
	hurtbox.set_deferred("monitorable", false)
	visuals.hide_telegraph()
	visuals.play_defeat()
	_set_engaged(false)
	defeated.emit(self)
	get_tree().create_timer(DESPAWN_DELAY).timeout.connect(queue_free)


## Locks respec / loadout swaps / teleports while the fight is on (Player.boss_fight_active).
func _set_engaged(value: bool) -> void:
	if engaged == value:
		return
	engaged = value
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player != null:
		player.set_boss_fight_active(value)
