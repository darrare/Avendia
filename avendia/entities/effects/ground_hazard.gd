class_name GroundHazard
extends Node2D
## Lingering damage zone (e.g. Aftershock's molten ground). Pure timing: every
## `tick_interval` it calls `on_tick(center, size)`, and the owning skill resolves
## the hits. Its look lives in the Visuals child.

var size: Vector2 = Vector2(220.0, 40.0)
var duration: float = 3.0
var tick_interval: float = 0.5
var on_tick: Callable

var _elapsed: float = 0.0
var _next_tick: float = 0.0

@onready var visuals: Node2D = $Visuals


static func spawn(parent: Node, center: Vector2, new_size: Vector2, new_duration: float, interval: float, callback: Callable, color: Color) -> GroundHazard:
	var hazard: GroundHazard = (load("res://entities/effects/ground_hazard.tscn") as PackedScene).instantiate() as GroundHazard
	hazard.size = new_size
	hazard.duration = new_duration
	hazard.tick_interval = maxf(0.05, interval)
	hazard.on_tick = callback
	hazard.z_index = 5
	parent.add_child(hazard)
	hazard.global_position = center
	var polygon: Polygon2D = hazard.visuals.get_node(^"Fill") as Polygon2D
	var half: Vector2 = new_size * 0.5
	polygon.polygon = PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)])
	polygon.color = Color(color, 0.55)
	return hazard


func _physics_process(delta: float) -> void:
	_elapsed += delta
	while _elapsed >= _next_tick and _next_tick < duration:
		_next_tick += tick_interval
		if on_tick.is_valid():
			on_tick.call(global_position, size)
	var remaining: float = duration - _elapsed
	visuals.modulate.a = clampf(remaining / 0.4, 0.0, 1.0) * (0.85 + 0.15 * sin(_elapsed * 12.0))
	if _elapsed >= duration:
		queue_free()
