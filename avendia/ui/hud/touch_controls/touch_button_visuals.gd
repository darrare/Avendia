class_name TouchButtonVisuals
extends Node2D
## Graybox look for a TouchScreenButton: disc, rim, glyph, cooldown pie and timer.

@export var radius: float = 60.0
@export var base_color: Color = Color(0.25, 0.3, 0.45)
@export var glyph: String = ""
@export var font_size: int = 30

var _disc: Polygon2D
var _rim: Line2D
var _cooldown: Polygon2D
var _glyph_label: Label
var _timer_label: Label
var _pressed: bool = false
var _has_cooldown: bool = true


func _ready() -> void:
	_disc = _make_polygon(PolyUtil.circle(radius), Color(base_color, 0.55))
	_cooldown = _make_polygon(PackedVector2Array(), Color(0.02, 0.03, 0.08, 0.7))
	_rim = PolyUtil.outline(radius, 6.0, Color(1.0, 1.0, 1.0, 0.65))
	add_child(_rim)
	_glyph_label = _make_label(glyph, font_size, Color.WHITE)
	_timer_label = _make_label("", int(float(font_size) * 0.8), Color(1.0, 0.95, 0.7))
	_timer_label.visible = false


func set_glyph(text: String, color: Color) -> void:
	glyph = text
	base_color = color
	_glyph_label.text = text
	_disc.color = Color(color, 0.55)


## Skills with cooldown <= 0 never show the pie or timer.
func set_has_cooldown(has_cooldown: bool) -> void:
	_has_cooldown = has_cooldown
	if not has_cooldown:
		set_cooldown(0.0, 0.0)


func set_cooldown(ratio: float, seconds: float) -> void:
	var cooling: bool = _has_cooldown and ratio > 0.0 and seconds > 0.0
	# Clamp away degenerate slivers / closed full circles that fail triangulation.
	var pie_ratio: float = clampf(ratio, 0.0, 0.995)
	_cooldown.polygon = PolyUtil.pie(radius - 2.0, pie_ratio) if cooling and pie_ratio > 0.01 else PackedVector2Array()
	_timer_label.visible = cooling
	_glyph_label.visible = not cooling
	if cooling:
		_timer_label.text = "%.1f" % seconds if seconds < 10.0 else str(ceili(seconds))


func set_available(available: bool) -> void:
	modulate = Color.WHITE if available else Color(0.6, 0.6, 0.7, 0.75)


func set_pressed(pressed: bool) -> void:
	_pressed = pressed
	scale = Vector2.ONE * (0.9 if pressed else 1.0)
	_rim.default_color = Color(1.0, 0.9, 0.5, 0.95) if pressed else Color(1.0, 1.0, 1.0, 0.65)


func _make_polygon(points: PackedVector2Array, color: Color) -> Polygon2D:
	var polygon: Polygon2D = Polygon2D.new()
	polygon.polygon = points
	polygon.color = color
	add_child(polygon)
	return polygon


func _make_label(text: String, size: int, color: Color) -> Label:
	var settings: LabelSettings = LabelSettings.new()
	settings.font_size = size
	settings.font_color = color
	settings.outline_size = 6
	settings.outline_color = Color(0.05, 0.05, 0.1)
	var label: Label = Label.new()
	label.text = text
	label.label_settings = settings
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(radius * 2.0, radius * 2.0)
	label.position = Vector2(-radius, -radius)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
