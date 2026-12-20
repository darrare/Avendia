class_name DeathPopup
extends CanvasLayer
## Modal "You have fallen!" popup. The player is locked until the single button is
## pressed; GameWorld handles the respawn.

signal confirmed

var _title: Label
var _button: Button


func _ready() -> void:
	layer = 40
	visible = false
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.0, 0.0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.08, 0.07, 0.1, 0.98), 16, 36.0)
	style.border_color = Color(0.85, 0.3, 0.3)
	style.set_border_width_all(3)
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 22)
	panel.add_child(box)
	_title = UiKit.label("You have fallen!", 54, Color(1.0, 0.45, 0.4))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_button = UiKit.button("", 620.0)
	_button.custom_minimum_size.y = 110.0
	_button.add_theme_font_size_override(&"font_size", 30)
	_button.pressed.connect(_on_pressed)
	box.add_child(_button)


## `destination_name` is shown on the button ("Greenhollow Village").
func show_popup(destination_name: String) -> void:
	_button.text = "Return to %s" % destination_name
	visible = true


func _on_pressed() -> void:
	visible = false
	confirmed.emit()
