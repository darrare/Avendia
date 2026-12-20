class_name MeadowEnemy
extends CharacterBody2D
## Zone 1 monster (docs/CONTENT_ZONE1.md §4). Patrols its spawn platform, walks toward
## a nearby player on the same tier and hurts on contact. Origin is at the feet.
## Stats come from an EnemyDef. A defeat by a character whose power rating is >= 2x
## Max HP is a silent Multi-Kill (OverkillRules): defeated(enemy, kill_count).

signal defeated(enemy: MeadowEnemy, kill_count: int)

const GRAVITY: float = 2600.0
const AGGRO_RANGE_X: float = 560.0
const AGGRO_RANGE_Y: float = 130.0
const CONTACT_COOLDOWN: float = 1.0
const CONTACT_PADDING: Vector2 = Vector2(26.0, 40.0)
const KNOCKBACK_SPEED: float = 260.0
const KNOCKBACK_DECAY: float = 1400.0
const DESPAWN_DELAY: float = 0.4

var def: EnemyDef
var current_health: int = 0
var patrol_min_x: float = 0.0
var patrol_max_x: float = 0.0

var _alive: bool = false
var _direction: float = 1.0
var _contact_timer: float = 0.0
var _knockback: float = 0.0
var _slow_factor: float = 1.0
var _slow_timer: float = 0.0
## Flash Freeze: frozen solid (no movement, no contact damage).
var _freeze_timer: float = 0.0
var _turn_timer: float = 0.0
var _number_stack: DamageNumberStack = DamageNumberStack.new()

@onready var visuals: MeadowEnemyVisuals = $Visuals
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var number_anchor: Marker2D = $NumberAnchor
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D


## Call right after add_child(): sizes the body and starts life.
func setup(new_def: EnemyDef, left_x: float, right_x: float) -> void:
	def = new_def
	patrol_min_x = left_x
	patrol_max_x = right_x
	current_health = def.max_hp
	_direction = 1.0 if randf() < 0.5 else -1.0
	_turn_timer = randf_range(1.0, 3.0)
	var body: RectangleShape2D = RectangleShape2D.new()
	body.size = Vector2(def.body_size.x * 0.7, def.body_size.y)
	body_shape.shape = body
	body_shape.position = Vector2(0.0, -def.body_size.y * 0.5)
	var hurt: RectangleShape2D = RectangleShape2D.new()
	hurt.size = def.body_size + Vector2(20.0, 20.0)
	hurt_shape.shape = hurt
	hurt_shape.position = Vector2(0.0, -def.body_size.y * 0.5)
	number_anchor.position = Vector2(0.0, -def.body_size.y - 70.0)
	hurtbox.add_to_group(Hurtbox.ENEMY_GROUP)
	hurtbox.hit_received.connect(_on_hit_received)
	visuals.build(def)
	visuals.set_health_ratio(1.0)
	visuals.play_spawn()
	_alive = true


func is_alive() -> bool:
	return _alive


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_contact_timer = maxf(0.0, _contact_timer - delta)
	_slow_timer = maxf(0.0, _slow_timer - delta)
	_freeze_timer = maxf(0.0, _freeze_timer - delta)
	if _slow_timer <= 0.0:
		_slow_factor = 1.0
	velocity.y = minf(velocity.y + GRAVITY * delta, 2000.0)
	var player: Player = _find_player()
	var walk: float = _decide_direction(player, delta)
	_knockback = move_toward(_knockback, 0.0, KNOCKBACK_DECAY * delta)
	velocity.x = walk * def.move_speed * _slow_factor + _knockback
	if _freeze_timer > 0.0:
		velocity.x = 0.0
	move_and_slide()
	global_position.x = clampf(global_position.x, patrol_min_x, patrol_max_x)
	if walk != 0.0:
		visuals.set_facing(walk)
	if player != null and _freeze_timer <= 0.0:
		_try_contact_damage(player)


func _find_player() -> Player:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null or not player.visible or player.combat == null:
		return null
	return player


## Mirror Flicker: the nearest arcane decoy within its taunt radius, else null.
func _find_decoy() -> ArcaneDecoy:
	var best: ArcaneDecoy = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(ArcaneDecoy.GROUP):
		var decoy: ArcaneDecoy = node as ArcaneDecoy
		if decoy == null:
			continue
		var distance: float = decoy.global_position.distance_to(global_position)
		if distance <= decoy.taunt_radius and distance < best_distance:
			best_distance = distance
			best = decoy
	return best


## Patrol back and forth; chase a decoy (taunt) or a player on (about) the same tier.
func _decide_direction(player: Player, delta: float) -> float:
	var decoy: ArcaneDecoy = _find_decoy()
	if decoy != null:
		var decoy_dx: float = decoy.global_position.x - global_position.x
		return 0.0 if absf(decoy_dx) < def.body_size.x * 0.4 else signf(decoy_dx)
	if player != null:
		var dx: float = player.global_position.x - global_position.x
		var dy: float = player.global_position.y - global_position.y
		if absf(dx) <= AGGRO_RANGE_X and absf(dy) <= AGGRO_RANGE_Y:
			if absf(dx) < def.body_size.x * 0.4:
				return 0.0
			return signf(dx)
	_turn_timer -= delta
	if _turn_timer <= 0.0 or global_position.x <= patrol_min_x + 1.0 or global_position.x >= patrol_max_x - 1.0:
		if _turn_timer <= 0.0:
			_turn_timer = randf_range(1.5, 4.0)
			_direction = 1.0 if randf() < 0.5 else -1.0
		elif global_position.x <= patrol_min_x + 1.0:
			_direction = 1.0
		else:
			_direction = -1.0
	return _direction


func _try_contact_damage(player: Player) -> void:
	if _contact_timer > 0.0:
		return
	var center: Vector2 = global_position + Vector2(0.0, -def.body_size.y * 0.5)
	var offset: Vector2 = player.get_body_center() - center
	if absf(offset.x) > def.body_size.x * 0.5 + CONTACT_PADDING.x or absf(offset.y) > def.body_size.y * 0.5 + CONTACT_PADDING.y:
		return
	_contact_timer = CONTACT_COOLDOWN
	player.take_damage(float(def.atk), StatIds.PHYSICAL, hurtbox)


func _on_hit_received(hit: HitData) -> void:
	if not _alive:
		return
	if not hit.is_damaging:
		if hit.pull_distance > 0.0:  # Vortex Blade / Impaling Charge: horizontal pull
			var step: float = minf(hit.pull_distance, absf(hit.pull_to.x - global_position.x))
			global_position.x = clampf(global_position.x + signf(hit.pull_to.x - global_position.x) * step, patrol_min_x, patrol_max_x)
		visuals.play_hit(hit.knockback_direction, false)
		return
	hit.amount = CombatCalculator.compute_incoming_damage(hit.raw_amount, 0.0, 0.0)
	var kills: int = OverkillRules.get_kill_count(hit.power_rating, def.max_hp)
	current_health = maxi(0, current_health - hit.amount)
	if hit.slow_duration > 0.0:
		_slow_factor = clampf(1.0 - hit.slow_percent, 0.1, 1.0)
		_slow_timer = hit.slow_duration
		visuals.play_chill(hit.slow_duration)
	if hit.freeze_duration > 0.0:
		_freeze_timer = hit.freeze_duration
		visuals.play_chill(hit.freeze_duration)
	if hit.knockback != 0.0:
		_knockback = hit.knockback_direction * KNOCKBACK_SPEED * clampf(absf(hit.knockback), 0.3, 2.0)
	_number_stack.spawn(get_parent(), number_anchor.global_position, hit)
	var ratio: float = float(current_health) / float(def.max_hp)
	hurtbox.health_ratio = ratio
	visuals.set_health_ratio(ratio)
	visuals.play_hit(hit.knockback_direction, hit.is_crit())
	if current_health == 0:
		_defeat(kills)


func _defeat(kills: int) -> void:
	_alive = false
	hurtbox.set_deferred("monitorable", false)
	visuals.play_defeat()
	defeated.emit(self, kills)
	get_tree().create_timer(DESPAWN_DELAY).timeout.connect(queue_free)
