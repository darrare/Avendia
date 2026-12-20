class_name FloatingLabel
extends Label
## World-space text popup (MULTI-KILL, quest toasts above heads). Frees itself.


static func spawn(parent: Node, world_position: Vector2, text_value: String, color: Color, font_size: int = 40) -> FloatingLabel:
	var label: FloatingLabel = FloatingLabel.new()
	var settings: LabelSettings = LabelSettings.new()
	settings.font_size = font_size
	settings.font_color = color
	settings.outline_size = 8
	settings.outline_color = Color(0.08, 0.05, 0.12)
	label.label_settings = settings
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(520.0, float(font_size) * 1.5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 100
	parent.add_child(label)
	label.global_position = world_position - Vector2(label.size.x * 0.5, label.size.y * 0.5)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 120.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tween.chain().tween_callback(label.queue_free)
	return label
