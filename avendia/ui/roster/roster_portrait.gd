class_name RosterPortrait
extends Button
## One roster slot button: a class-coloured portrait with the character's
## initial, name and level, or "+ New" / "Locked" for empty slots.

enum Mode { CHARACTER, EMPTY, LOCKED }

const SIZE: Vector2 = Vector2(104.0, 104.0)

var slot_index: int = -1
var mode: Mode = Mode.EMPTY
var _style: StyleBoxFlat


func _init() -> void:
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	clip_text = true
	add_theme_font_size_override(&"font_size", 17)
	_style = UiKit.panel_style(Color(0.1, 0.11, 0.16, 0.92), 14, 6.0)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, _style)


func show_character(character: CharacterData, active: bool) -> void:
	mode = Mode.CHARACTER
	var class_def: ClassJobDef = ClassCatalog.get_class_def(character.class_id)
	var color: Color = class_def.hud_color if class_def != null else Color.WHITE
	text = "%s\n%s\nLv.%d" % [character.display_name.substr(0, 1).to_upper(), character.display_name, character.level]
	tooltip_text = "%s · %s Lv.%d%s" % [character.display_name, class_def.display_name if class_def != null else "?", character.level, " (active)" if active else ""]
	add_theme_color_override(&"font_color", color.lightened(0.35))
	_style.bg_color = color.darkened(0.7 if active else 0.8)
	_style.border_color = Color(1.0, 0.92, 0.55) if active else color.darkened(0.3)
	_style.set_border_width_all(4 if active else 2)


func show_empty() -> void:
	mode = Mode.EMPTY
	text = "+\nNew"
	tooltip_text = "Create a character"
	add_theme_color_override(&"font_color", Color(0.6, 0.9, 0.65))
	_style.bg_color = Color(0.08, 0.1, 0.1, 0.85)
	_style.border_color = Color(0.35, 0.6, 0.4)
	_style.set_border_width_all(2)


func show_locked() -> void:
	mode = Mode.LOCKED
	text = "Locked"
	tooltip_text = "More roster slots unlock through quests"
	add_theme_color_override(&"font_color", Color(0.5, 0.52, 0.6))
	_style.bg_color = Color(0.07, 0.07, 0.1, 0.8)
	_style.border_color = Color(0.25, 0.26, 0.33)
	_style.set_border_width_all(2)
