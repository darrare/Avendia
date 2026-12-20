class_name MeadowEnemyVisuals
extends Node2D
## Graybox silhouette + HP bar for the five Zone 1 monsters. Built from the
## EnemyDef's shape_kind/tint so real sprites can replace this node's children later
## (Phase 5B) without touching MeadowEnemy's physics or combat code.

var _body: Node2D
var _bar_fill: ColorRect
var _bar_width: float = 0.0
var _hit_tween: Tween
var _chill_tween: Tween


func build(def: EnemyDef) -> void:
	for child: Node in get_children():
		child.queue_free()
	var w: float = def.body_size.x
	var h: float = def.body_size.y
	_body = Node2D.new()
	_body.name = "Body"
	add_child(_body)
	var base: Color = def.tint
	var dark: Color = base.darkened(0.35)
	match def.shape_kind:
		&"shroom":
			_poly(PackedVector2Array([Vector2(-w * 0.18, 0.0), Vector2(w * 0.18, 0.0), Vector2(w * 0.16, -h * 0.5), Vector2(-w * 0.16, -h * 0.5)]), Color(0.96, 0.9, 0.78))
			_poly(PackedVector2Array([Vector2(-w * 0.5, -h * 0.45), Vector2(-w * 0.3, -h * 0.85), Vector2(0.0, -h), Vector2(w * 0.3, -h * 0.85), Vector2(w * 0.5, -h * 0.45)]), base)
			_poly(PackedVector2Array([Vector2(-w * 0.12, -h * 0.82), Vector2(w * 0.04, -h * 0.82), Vector2(w * 0.04, -h * 0.68), Vector2(-w * 0.12, -h * 0.68)]), Color(1, 1, 1, 0.85))
		&"stump":
			_poly(PackedVector2Array([Vector2(-w * 0.45, 0.0), Vector2(w * 0.45, 0.0), Vector2(w * 0.38, -h * 0.85), Vector2(-w * 0.38, -h * 0.85)]), base)
			_poly(PackedVector2Array([Vector2(-w * 0.45, -h * 0.7), Vector2(w * 0.45, -h * 0.7), Vector2(w * 0.4, -h), Vector2(-w * 0.4, -h)]), Color(0.36, 0.62, 0.3))
			_poly(PackedVector2Array([Vector2(-w * 0.2, -h * 0.55), Vector2(-w * 0.06, -h * 0.55), Vector2(-w * 0.06, -h * 0.45), Vector2(-w * 0.2, -h * 0.45)]), Color(1, 0.95, 0.6))
			_poly(PackedVector2Array([Vector2(w * 0.06, -h * 0.55), Vector2(w * 0.2, -h * 0.55), Vector2(w * 0.2, -h * 0.45), Vector2(w * 0.06, -h * 0.45)]), Color(1, 0.95, 0.6))
		&"sprite":
			_poly(PackedVector2Array([Vector2(-w * 0.15, -h * 0.2), Vector2(w * 0.15, -h * 0.2), Vector2(w * 0.12, -h * 0.75), Vector2(-w * 0.12, -h * 0.75)]), base)
			_poly(PackedVector2Array([Vector2(-w * 0.5, -h * 0.5), Vector2(-w * 0.1, -h * 0.4), Vector2(-w * 0.1, -h * 0.7), Vector2(-w * 0.45, -h * 0.9)]), Color(1, 1, 1, 0.65))
			_poly(PackedVector2Array([Vector2(w * 0.5, -h * 0.5), Vector2(w * 0.1, -h * 0.4), Vector2(w * 0.1, -h * 0.7), Vector2(w * 0.45, -h * 0.9)]), Color(1, 1, 1, 0.65))
			_poly(PackedVector2Array([Vector2(-w * 0.12, -h * 0.75), Vector2(w * 0.12, -h * 0.75), Vector2(w * 0.1, -h), Vector2(-w * 0.1, -h)]), dark)
		&"hornet":
			_poly(PackedVector2Array([Vector2(-w * 0.5, -h * 0.35), Vector2(w * 0.2, -h * 0.2), Vector2(w * 0.2, -h * 0.65), Vector2(-w * 0.5, -h * 0.7)]), base)
			_poly(PackedVector2Array([Vector2(-w * 0.3, -h * 0.28), Vector2(-w * 0.2, -h * 0.27), Vector2(-w * 0.2, -h * 0.68), Vector2(-w * 0.3, -h * 0.68)]), Color(0.15, 0.1, 0.05))
			_poly(PackedVector2Array([Vector2(w * 0.2, -h * 0.3), Vector2(w * 0.5, -h * 0.45), Vector2(w * 0.2, -h * 0.6)]), Color(0.2, 0.15, 0.1))
			_poly(PackedVector2Array([Vector2(-w * 0.1, -h * 0.7), Vector2(w * 0.1, -h), Vector2(w * 0.3, -h * 0.7)]), Color(1, 1, 1, 0.6))
		_:
			_poly(PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.42, -h * 0.55), Vector2(0.0, -h), Vector2(-w * 0.42, -h * 0.55)]), base)
			_poly(PackedVector2Array([Vector2(-w * 0.2, -h * 0.5), Vector2(-w * 0.08, -h * 0.5), Vector2(-w * 0.08, -h * 0.38), Vector2(-w * 0.2, -h * 0.38)]), Color(0.1, 0.15, 0.1))
			_poly(PackedVector2Array([Vector2(w * 0.08, -h * 0.5), Vector2(w * 0.2, -h * 0.5), Vector2(w * 0.2, -h * 0.38), Vector2(w * 0.08, -h * 0.38)]), Color(0.1, 0.15, 0.1))
	# HP bar above the head.
	var bar: Node2D = Node2D.new()
	bar.name = "HealthBar"
	bar.position = Vector2(0.0, -h - 22.0)
	add_child(bar)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.1, 0.08, 0.1, 0.85)
	back.position = Vector2(-42.0, -6.0)
	back.size = Vector2(84.0, 12.0)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(back)
	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.9, 0.3, 0.3)
	_bar_fill.position = Vector2(-40.0, -4.0)
	_bar_fill.size = Vector2(80.0, 8.0)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_bar_fill)
	_bar_width = 80.0


func set_health_ratio(ratio: float) -> void:
	if _bar_fill != null:
		_bar_fill.size.x = _bar_width * clampf(ratio, 0.0, 1.0)


func set_facing(direction: float) -> void:
	if _body != null and direction != 0.0:
		_body.scale.x = signf(direction)


func play_hit(direction: float, is_crit: bool) -> void:
	if _body == null:
		return
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	_body.rotation = deg_to_rad(14.0 if is_crit else 8.0) * signf(direction)
	_body.modulate = Color(2.2, 2.2, 2.2) if is_crit else Color(1.6, 1.6, 1.6)
	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(_body, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(_body, "modulate", Color.WHITE, 0.15)


func play_chill(duration: float) -> void:
	if _body == null:
		return
	if _chill_tween != null and _chill_tween.is_valid():
		_chill_tween.kill()
	_body.modulate = Color(0.6, 0.85, 1.4)
	_chill_tween = create_tween()
	_chill_tween.tween_property(_body, "modulate", Color.WHITE, duration)


func play_spawn() -> void:
	scale = Vector2(1.0, 0.1)
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)


func play_defeat() -> void:
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.4, 0.1), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)


func _poly(points: PackedVector2Array, color: Color) -> void:
	var polygon: Polygon2D = Polygon2D.new()
	polygon.polygon = points
	polygon.color = color
	_body.add_child(polygon)
