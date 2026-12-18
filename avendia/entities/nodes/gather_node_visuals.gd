class_name GatherNodeVisuals
extends Node2D
## Graybox presentation for GatherNode: gentle idle bob + nameplate.

@onready var shape_root: Node2D = $Shape
@onready var nameplate: Label = $Nameplate

var _time: float = 0.0


func set_display_name(text: String) -> void:
	nameplate.text = text


func _process(delta: float) -> void:
	_time += delta
	shape_root.scale = Vector2(1.0 + sin(_time * 2.4) * 0.03, 1.0 - sin(_time * 2.4) * 0.03)
