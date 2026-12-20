class_name GatherNodeVisuals
extends Node2D
## Graybox presentation for GatherNode: gentle idle bob, nameplate, a harvest
## progress bar and a pop when a tick completes.

const BAR_SIZE: Vector2 = Vector2(110.0, 10.0)
const BAR_TOP: float = -166.0

@onready var shape_root: Node2D = $Shape
@onready var nameplate: Label = $Nameplate

var _time: float = 0.0
var _pop: float = 0.0
var _bar_root: Node2D
var _bar_fill: Polygon2D


func _ready() -> void:
	_bar_root = Node2D.new()
	_bar_root.position = Vector2(-BAR_SIZE.x * 0.5, BAR_TOP)
	_bar_root.visible = false
	add_child(_bar_root)
	var back: Polygon2D = Polygon2D.new()
	back.color = Color(0.02, 0.04, 0.02, 0.8)
	back.polygon = _rect(-3.0, -3.0, BAR_SIZE.x + 6.0, BAR_SIZE.y + 6.0)
	_bar_root.add_child(back)
	_bar_fill = Polygon2D.new()
	_bar_fill.color = Color(0.55, 0.95, 0.4, 1.0)
	_bar_fill.polygon = _rect(0.0, 0.0, BAR_SIZE.x, BAR_SIZE.y)
	_bar_root.add_child(_bar_fill)


func set_display_name(text: String) -> void:
	nameplate.text = text


## 0 hides the bar; otherwise fills it left to right.
func set_progress(ratio: float) -> void:
	_bar_root.visible = ratio > 0.0
	_bar_fill.scale.x = clampf(ratio, 0.0, 1.0)


func play_tick() -> void:
	_pop = 1.0


func _process(delta: float) -> void:
	_time += delta
	_pop = maxf(0.0, _pop - delta * 4.0)
	var wobble: float = sin(_time * 2.4) * 0.03
	var pop: float = _pop * 0.12
	shape_root.scale = Vector2(1.0 + wobble + pop, 1.0 - wobble - pop)


func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
