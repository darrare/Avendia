class_name GroundDrop
extends Area2D
## Physical loot on the ground (gear, material/potion stacks, gold). Pops out in
## an arc, lands on solid floors or one-way platforms, then is collected when the
## player walks over it (short arm delay plus a small magnet pull), then flies to
## the player's centre and is added to the character's bag on arrival.

const GRAVITY: float = 2600.0
## After landing, a drop sits still this long before it can be collected.
const LAND_SETTLE: float = 0.3
## Magnet reach in px (from the player's body centre) at level 1: deliberately tiny.
## StatIds.PICKUP_RADIUS adds to it for every character, manual or Auto.
const BASE_PICKUP_RADIUS: float = 24.0
const LIFETIME: float = 120.0
const COLLECT_START_SPEED: float = 450.0
const COLLECT_MAX_SPEED: float = 2600.0
const COLLECT_ACCEL: float = 6500.0
const COLLECT_ARRIVE_DIST: float = 20.0
const COLLECT_TIMEOUT: float = 0.7
const KILL_Y: float = 6000.0
## Group of every ground stack (consolidated station overflow looks stacks up here).
const STACK_GROUP: StringName = &"ground_stacks"
## Nudge drops above the floor so the pickup area overlaps the player's body.
const REST_OFFSET: float = 2.0

var payload: LootPayload
var velocity: Vector2 = Vector2.ZERO
var landed: bool = false
## Loot Fountain drops (offline gains) never expire.
var fountain: bool = false
var _age: float = 0.0
var _landed_age: float = 0.0
var _magnet_target: Player
var _blocked_notice_cooldown: float = 0.0
## Pickup flight (MapleStory style): the drop is claimed and homes in on the player.
var _collecting: bool = false
var _collect_time: float = 0.0
var _collect_speed: float = COLLECT_START_SPEED

@onready var visuals: GroundDropVisuals = $Visuals


## Spawns a drop at `world_position` flying with `launch_velocity`.
static func spawn(parent: Node, world_position: Vector2, new_payload: LootPayload, launch_velocity: Vector2, from_fountain: bool = false) -> GroundDrop:
	var scene: PackedScene = load("res://entities/drops/ground_drop.tscn")
	var drop: GroundDrop = scene.instantiate() as GroundDrop
	drop.fountain = from_fountain
	drop.payload = new_payload
	drop.velocity = launch_velocity
	drop.position = world_position
	parent.add_child(drop)
	drop.global_position = world_position
	return drop


## Station overflow (Crafting Bench / Anvil / Cauldron output that doesn't fit the bag): ONE consolidated
## stack per `item_id` carrying its remaining `qty`. An existing stack beside the station absorbs more.
static func spawn_consolidated(parent: Node, world_position: Vector2, item_id: StringName, qty: int) -> GroundDrop:
	if qty <= 0:
		return null
	for node: Node in parent.get_tree().get_nodes_in_group(STACK_GROUP):
		var existing: GroundDrop = node as GroundDrop
		if existing != null and existing.payload.kind == LootPayload.Kind.STACK and existing.payload.stack_id == item_id and not existing._collecting:
			existing.payload.amount += qty
			existing.refresh_label()
			return existing
	return spawn(parent, world_position, LootPayload.stack(item_id, qty), Vector2(randf_range(-60.0, 60.0), -700.0))


## Fans several drops out in a fountain above `world_position`.
static func spawn_burst(parent: Node, world_position: Vector2, payloads: Array[LootPayload]) -> Array[GroundDrop]:
	var drops: Array[GroundDrop] = []
	var count: int = payloads.size()
	for i: int in count:
		var spread: float = 0.0 if count <= 1 else lerpf(-1.0, 1.0, float(i) / float(count - 1))
		var launch: Vector2 = Vector2(spread * minf(90.0 + 22.0 * float(count), 360.0) + randf_range(-25.0, 25.0), randf_range(-980.0, -820.0))
		drops.append(spawn(parent, world_position, payloads[i], launch))
	return drops


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << (PhysicsLayers.PLAYER_BODY - 1)
	monitorable = false
	if payload.kind == LootPayload.Kind.STACK:
		add_to_group(STACK_GROUP)
	visuals.setup(payload.get_label(), payload.get_color(), payload.kind, payload.item.rarity if payload.kind == LootPayload.Kind.GEAR else &"")


func _physics_process(delta: float) -> void:
	_age += delta
	_blocked_notice_cooldown = maxf(0.0, _blocked_notice_cooldown - delta)
	if _collecting:
		_fly_to_player(delta)
		return
	if (_age >= LIFETIME and not fountain) or global_position.y > KILL_Y:
		queue_free()
		return
	if _magnet_target != null:
		if not _magnet_valid(_magnet_target):
			# Lost the player (out of reach, or the bag filled up): drop back to the floor.
			_magnet_target = null
			landed = false
			_landed_age = 0.0
			velocity = Vector2.ZERO
		else:
			_begin_collect(_magnet_target)
			return
	if not landed:
		_fall(delta)
		return
	_landed_age += delta
	if _landed_age < LAND_SETTLE:
		return
	var player: Player = _find_player()
	if player == null:
		return
	if not payload.can_collect(AccountManager.data):
		# Full bag: the drop just sits there; remind the player now and then.
		if _is_touching(player):
			_notify_full()
		return
	if _is_touching(player) or _magnet_valid(player):
		_begin_collect(player)


func _fall(delta: float) -> void:
	velocity.y += GRAVITY * delta
	var from: Vector2 = global_position
	var to: Vector2 = from + velocity * delta
	var mask: int = PhysicsLayers.BIT_WORLD_SOLID | (PhysicsLayers.BIT_ONE_WAY_PLATFORM if velocity.y > 0.0 else 0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, mask)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
		return
	var normal: Vector2 = hit.get("normal", Vector2.UP)
	var point: Vector2 = hit.get("position", to)
	if normal.y < -0.5:
		global_position = point - Vector2(0.0, REST_OFFSET)
		velocity = Vector2.ZERO
		landed = true
		visuals.play_land()
	else:
		# Walls / ceilings: stop sideways or upward motion and keep falling.
		global_position = point + normal * 2.0
		if absf(normal.x) > 0.5:
			velocity.x = 0.0
		if normal.y > 0.5:
			velocity.y = 0.0


## Nearest controlled player, if any.
func _find_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var player: Player = node as Player
		if player != null and player.visible and player.combat != null:
			return player
	return null


## Magnet reach: tiny base plus the PICKUP_RADIUS stat. Never pulls with a full bag.
func _magnet_valid(player: Player) -> bool:
	if not is_instance_valid(player) or player.combat == null or not payload.can_collect(AccountManager.data):
		return false
	var reach: float = BASE_PICKUP_RADIUS + player.combat.modifiers.get_value(StatIds.PICKUP_RADIUS)
	return player.get_body_center().distance_to(global_position) <= reach


func _is_touching(player: Player) -> bool:
	return get_overlapping_bodies().has(player)


func _begin_collect(player: Player) -> void:
	_collecting = true
	_collect_time = 0.0
	_collect_speed = COLLECT_START_SPEED
	_magnet_target = player


func _fly_to_player(delta: float) -> void:
	_collect_time += delta
	var player: Player = _magnet_target
	if not is_instance_valid(player) or player.combat == null:
		_collecting = false
		_magnet_target = null
		landed = false
		velocity = Vector2.ZERO
		visuals.set_collect_progress(0.0)
		return
	# Aim so the gem itself (drawn ~15 px above the origin) ends on the body centre.
	var target: Vector2 = player.get_body_center() + Vector2(0.0, 15.0)
	_collect_speed = minf(_collect_speed + COLLECT_ACCEL * delta, COLLECT_MAX_SPEED)
	global_position = global_position.move_toward(target, _collect_speed * delta)
	var distance: float = global_position.distance_to(target)
	visuals.set_collect_progress(clampf(_collect_time / COLLECT_TIMEOUT, 0.0, 1.0))
	if distance <= COLLECT_ARRIVE_DIST or _collect_time >= COLLECT_TIMEOUT:
		_collecting = false
		_try_collect()


## Re-reads the payload's name / quantity (partial pickup, merged station overflow).
func refresh_label() -> void:
	visuals.set_label_text(payload.get_label())


func _try_collect() -> void:
	var before: int = payload.amount
	var taken_label: String = payload.get_label()
	if payload.collect(AccountManager.data):
		AccountManager.notify_loot_collected(taken_label, payload.get_color())
		queue_free()
		return
	if payload.kind == LootPayload.Kind.STACK and payload.amount < before:
		# Partial pickup: the bag took what fit; the rest stays on the ground, in place.
		var taken: int = before - payload.amount
		AccountManager.notify_loot_collected("%s x%d" % [ItemCatalog.get_stack_name(payload.stack_id), taken], payload.get_color())
		refresh_label()
	_magnet_target = null
	landed = false
	_landed_age = 0.0
	velocity = Vector2.ZERO
	visuals.set_collect_progress(0.0)
	_notify_full()


func _notify_full() -> void:
	if _blocked_notice_cooldown <= 0.0:
		_blocked_notice_cooldown = 3.0
		AccountManager.notify_blocked("Bag is full")
