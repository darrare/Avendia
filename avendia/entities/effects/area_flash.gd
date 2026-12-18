class_name AreaFlash
extends Node2D
## Graybox strike telegraph: briefly shows a skill's exact hitbox rectangle.
## Purely visual; frees itself. Replace with VFX sprites later.

var _size: Vector2 = Vector2.ONE
var _color: Color = Color.WHITE
var _duration: float = 0.18


static func spawn(parent: Node, world_center: Vector2, size: Vector2, color: Color, duration: float = 0.18) -> AreaFlash:
	var flash: AreaFlash = AreaFlash.new()
	flash._size = size
	flash._color = color
	flash._duration = duration
	flash.z_index = 50
	parent.add_child(flash)
	flash.global_position = world_center
	return flash


func _ready() -> void:
	var half: Vector2 = _size * 0.5
	var fill: Polygon2D = Polygon2D.new()
	fill.polygon = PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	fill.color = Color(_color, 0.35)
	add_child(fill)
	var outline: Line2D = Line2D.new()
	outline.points = fill.polygon
	outline.closed = true
	outline.width = 4.0
	outline.default_color = Color(_color.lightened(0.3), 0.9)
	add_child(outline)
	scale = Vector2(0.85, 0.85)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, _duration * 0.5).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, _duration).set_delay(_duration * 0.3)
	tween.chain().tween_callback(queue_free)
