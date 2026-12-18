class_name CombatQuery
extends RefCounted
## Instant physics queries for strikes (no frame-late Area2D overlap bookkeeping).

const MAX_RESULTS: int = 32


static func hurtboxes_in_rect(world: World2D, center: Vector2, size: Vector2) -> Array[Hurtbox]:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, center)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = PhysicsLayers.BIT_ENEMY_HURTBOX
	var result: Array[Hurtbox] = []
	for entry: Dictionary in world.direct_space_state.intersect_shape(query, MAX_RESULTS):
		var collider: Object = entry.get("collider")
		var hurtbox: Hurtbox = collider as Hurtbox
		if hurtbox != null and hurtbox.is_active() and not result.has(hurtbox):
			result.append(hurtbox)
	return result


## Closest active hurtbox ahead of `from` along `direction` (-1/1) inside a rect,
## ranked by horizontal distance (used for Arcane Bolt homing). Targets behind the
## origin are ignored so a missile never steers toward something it cannot reach.
static func nearest_hurtbox_ahead(world: World2D, center: Vector2, size: Vector2, from: Vector2, direction: float) -> Hurtbox:
	var best: Hurtbox = null
	var best_distance: float = INF
	for hurtbox: Hurtbox in hurtboxes_in_rect(world, center, size):
		var ahead: float = (hurtbox.get_center().x - from.x) * signf(direction)
		if ahead <= 0.0:
			continue
		if ahead < best_distance:
			best_distance = ahead
			best = hurtbox
	return best
