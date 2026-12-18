class_name GroundDrop
extends Area2D
## Physical loot on the ground (gear, material/potion stacks, gold). Pops out in
## an arc, lands on solid floors or one-way platforms, then is collected when the
## player walks over it (short arm delay plus a small magnet pull). Collected
## loot goes into the Shared Account Bag through AccountManager.

const GRAVITY: float = 2600.0
const ARM_DELAY: float = 0.45
const MAGNET_RADIUS: float = 140.0
const MAGNET_SPEED: float = 900.0
const LIFETIME: float = 120.0
const KILL_Y: float = 6000.0
## Nudge drops above the floor so the pickup area overlaps the player's body.
const REST_OFFSET: float = 2.0

var payload: LootPayload
var velocity: Vector2 = Vector2.ZERO
var landed: bool = false
var _age: float = 0.0
var _magnet_target: Node2D
var _blocked_notice_cooldown: float = 0.0

@onready var visuals: GroundDropVisuals = $Visuals


## Spawns a drop at `world_position` flying with `launch_velocity`.
static func spawn(parent: Node, world_position: Vector2, new_payload: LootPayload, launch_velocity: Vector2) -> GroundDrop:
	var scene: PackedScene = load("res://entities/drops/ground_drop.tscn")
	var drop: GroundDrop = scene.instantiate() as GroundDrop
	drop.payload = new_payload
	drop.velocity = launch_velocity
	drop.position = world_position
	parent.add_child(drop)
	drop.global_position = world_position
	return drop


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
	visuals.setup(payload.get_label(), payload.get_color(), payload.kind, payload.item.rarity if payload.kind == LootPayload.Kind.GEAR else &"")


func _physics_process(delta: float) -> void:
	_age += delta
	_blocked_notice_cooldown = maxf(0.0, _blocked_notice_cooldown - delta)
	if _age >= LIFETIME or global_position.y > KILL_Y:
		queue_free()
		return
	if _age >= ARM_DELAY and _magnet_target == null:
		_magnet_target = _find_player_nearby()
	if _magnet_target != null and is_instance_valid(_magnet_target):
		var target: Vector2 = _magnet_target.global_position + Vector2(0.0, -60.0)
		global_position = global_position.move_toward(target, MAGNET_SPEED * delta)
		if global_position.distance_to(target) < 40.0:
			_try_collect()
		return
	if not landed:
		_fall(delta)
	if _age >= ARM_DELAY:
		for body: Node2D in get_overlapping_bodies():
			if body is Player:
				_try_collect()
				return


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


func _find_player_nearby() -> Node2D:
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var player: Node2D = node as Node2D
		if player != null and player.global_position.distance_to(global_position) <= MAGNET_RADIUS:
			return player
	return null


func _try_collect() -> void:
	if payload.collect(AccountManager.data):
		AccountManager.notify_loot_collected(payload.get_label(), payload.get_color())
		queue_free()
		return
	# Bag full: stay on the ground and stop magnetising.
	_magnet_target = null
	if not landed:
		velocity = Vector2.ZERO
	if _blocked_notice_cooldown <= 0.0:
		_blocked_notice_cooldown = 3.0
		AccountManager.notify_blocked("Bag is full")
