class_name GroundDropVisuals
extends Node2D
## Graybox look for a GroundDrop: a coloured gem/pouch/coin shape, a name label and
## a light beam for Epic and Legendary gear. Swap for sprites later.

var _bob_time: float = 0.0
var _shape: Polygon2D
var _landed: bool = false
var _base_y: float = 0.0
var _label: Label


## Pickup flight: `progress` 0..1 shrinks and fades the drop on its way to the player.
func set_collect_progress(progress: float) -> void:
	var fade: float = clampf((progress - 0.7) / 0.3, 0.0, 1.0)
	scale = Vector2.ONE * lerpf(1.0, 0.4, clampf(progress, 0.0, 1.0))
	modulate.a = 1.0 - 0.6 * fade


func setup(label_text: String, color: Color, kind: LootPayload.Kind, rarity: StringName) -> void:
	var rarity_index: int = ItemInstance.get_rarity_index(rarity)
	if kind == LootPayload.Kind.GEAR and rarity_index >= 3:
		var beam: Polygon2D = Polygon2D.new()
		beam.polygon = PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(4, -180), Vector2(-4, -180)])
		beam.color = Color(color.r, color.g, color.b, 0.28)
		add_child(beam)
	_shape = Polygon2D.new()
	match kind:
		LootPayload.Kind.GEAR:
			_shape.polygon = PackedVector2Array([Vector2(0, -17), Vector2(18, 0), Vector2(0, 17), Vector2(-18, 0)])
			_base_y = -17.0
		LootPayload.Kind.STACK:
			_shape.polygon = PolyUtil.circle(13.0, 10)
			_base_y = -13.0
		_:
			_shape.polygon = PolyUtil.circle(11.0, 8)
			_base_y = -11.0
	_shape.position.y = _base_y
	_shape.color = color
	add_child(_shape)
	var outline: Line2D = Line2D.new()
	outline.points = _shape.polygon
	outline.closed = true
	outline.width = 3.0
	outline.default_color = color.darkened(0.55)
	_shape.add_child(outline)
	if kind != LootPayload.Kind.GOLD:
		var label: Label = Label.new()
		_label = label
		label.text = label_text
		label.add_theme_font_size_override(&"font_size", 22)
		label.add_theme_color_override(&"font_color", color)
		label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override(&"outline_size", 6)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size = Vector2(320, 30)
		label.position = Vector2(-160, -72)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)


## Refreshes the name label (a consolidated stack shrinks / grows as it is picked up or merged).
func set_label_text(label_text: String) -> void:
	if _label != null:
		_label.text = label_text


func play_land() -> void:
	_landed = true
	var tween: Tween = create_tween()
	scale = Vector2(1.25, 0.75)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18)


func _process(delta: float) -> void:
	if not _landed or _shape == null:
		return
	_bob_time += delta
	_shape.position.y = _base_y + sin(_bob_time * 3.0) * 3.0 - 3.0
