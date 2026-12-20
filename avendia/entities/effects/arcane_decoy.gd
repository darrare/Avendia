class_name ArcaneDecoy
extends Node2D
## Mirror Flicker decoy: taunts nearby enemies (they chase it instead of the player) and runs a
## callback (the detonation) when it expires. Graybox look lives in the Visuals child.

const GROUP: StringName = &"taunt_decoys"

var taunt_radius: float = 400.0
var lifetime: float = 2.0
var on_expire: Callable

var _elapsed: float = 0.0
var _visuals: Node2D


static func spawn(parent: Node, feet_position: Vector2, radius: float, duration: float, color: Color, callback: Callable) -> ArcaneDecoy:
	var decoy: ArcaneDecoy = ArcaneDecoy.new()
	decoy.taunt_radius = radius
	decoy.lifetime = duration
	decoy.on_expire = callback
	decoy.z_index = 4
	parent.add_child(decoy)
	decoy.global_position = feet_position
	decoy._build_visuals(color)
	return decoy


func _ready() -> void:
	add_to_group(GROUP)


func _build_visuals(color: Color) -> void:
	_visuals = Node2D.new()
	_visuals.name = "Visuals"
	add_child(_visuals)
	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(0.0, -96.0), Vector2(24.0, -48.0), Vector2(0.0, 0.0), Vector2(-24.0, -48.0)])
	body.color = Color(color, 0.6)
	_visuals.add_child(body)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _visuals != null:
		_visuals.modulate.a = 0.55 + 0.45 * absf(sin(_elapsed * 9.0))
	if _elapsed >= lifetime:
		if on_expire.is_valid():
			on_expire.call(global_position)
		queue_free()


## Body centre enemies steer toward.
func get_taunt_point() -> Vector2:
	return global_position + Vector2(0.0, -48.0)
