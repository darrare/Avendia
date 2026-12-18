class_name LootFeed
extends VBoxContainer
## Left-side pickup log: "+ Heartwood Claymore" lines in the loot's colour that
## fade out after a few seconds (newest at the bottom).

const MAX_LINES: int = 7
const SHOW_TIME: float = 3.5


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 2)
	alignment = BoxContainer.ALIGNMENT_END


func add_line(text: String, color: Color) -> void:
	var label: Label = UiKit.label(text, 22, color)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override(&"outline_size", 6)
	add_child(label)
	while get_child_count() > MAX_LINES:
		var oldest: Node = get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var tween: Tween = label.create_tween()
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)
