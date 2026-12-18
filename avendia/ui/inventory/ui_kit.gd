class_name UiKit
extends RefCounted
## Shared widget factory for code-built menus (no dependency on any panel).

const BUTTON_HEIGHT: float = 96.0


static func label(text: String, font_size: int, color: Color) -> Label:
	var result: Label = Label.new()
	result.text = text
	result.add_theme_font_size_override(&"font_size", font_size)
	result.add_theme_color_override(&"font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


## 96 px tall (touch-friendly) button that never steals keyboard focus.
static func button(text: String, width: float) -> Button:
	var result: Button = Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(width, BUTTON_HEIGHT)
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_size_override(&"font_size", 20)
	return result


static func panel_style(bg: Color, radius: int, margin: float) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style
