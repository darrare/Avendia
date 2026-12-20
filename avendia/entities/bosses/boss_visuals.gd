class_name BossVisuals
extends MeadowEnemyVisuals
## Graybox boss silhouette (same shape_kind builders as the monsters), a wide HP bar and a
## ground telegraph. All rendering lives here so BossBase stays pure logic.

const MIN_BAR_WIDTH: float = 240.0
const TELEGRAPH_COLOR: Color = Color(1.0, 0.25, 0.2)

var _telegraph_fill: Polygon2D
var _telegraph_frame: Line2D


func build_boss(def: EnemyDef) -> void:
	build(def)
	var bar_width: float = maxf(def.body_size.x, MIN_BAR_WIDTH)
	var bar: Node2D = get_node(^"HealthBar") as Node2D
	bar.position = Vector2(0.0, -def.body_size.y - 36.0)
	var back: ColorRect = bar.get_child(0) as ColorRect
	back.position = Vector2(-bar_width * 0.5 - 3.0, -9.0)
	back.size = Vector2(bar_width + 6.0, 18.0)
	_bar_fill.position = Vector2(-bar_width * 0.5, -6.0)
	_bar_fill.size = Vector2(bar_width, 12.0)
	_bar_width = bar_width
	_telegraph_fill = Polygon2D.new()
	_telegraph_fill.name = "TelegraphFill"
	_telegraph_fill.visible = false
	add_child(_telegraph_fill)
	_telegraph_frame = Line2D.new()
	_telegraph_frame.name = "TelegraphFrame"
	_telegraph_frame.visible = false
	_telegraph_frame.closed = true
	_telegraph_frame.width = 5.0
	_telegraph_frame.default_color = Color(TELEGRAPH_COLOR.lightened(0.3), 0.95)
	add_child(_telegraph_frame)


## Shows the danger zone (`area` in this node's local space) filling up as `progress` goes 0 -> 1.
func show_telegraph(area: Rect2, progress: float) -> void:
	var frame: PackedVector2Array = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	var filled: float = clampf(progress, 0.0, 1.0)
	var fill_area: Rect2 = Rect2(area.position + Vector2(0.0, area.size.y * (1.0 - filled)), Vector2(area.size.x, area.size.y * filled))
	_telegraph_frame.points = frame
	_telegraph_fill.polygon = PackedVector2Array([fill_area.position, Vector2(fill_area.end.x, fill_area.position.y), fill_area.end, Vector2(fill_area.position.x, fill_area.end.y)])
	_telegraph_fill.color = Color(TELEGRAPH_COLOR, 0.25 + 0.4 * filled)
	_telegraph_fill.visible = true
	_telegraph_frame.visible = true


func hide_telegraph() -> void:
	if _telegraph_fill != null:
		_telegraph_fill.visible = false
		_telegraph_frame.visible = false
