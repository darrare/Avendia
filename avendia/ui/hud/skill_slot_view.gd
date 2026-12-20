class_name SkillSlotView
extends Control
## One PC skill-bar slot: glyph, key hint, resource cost (after skill-tree
## overrides), charge count and a cooldown overlay.

const SLOT_SIZE: Vector2 = Vector2(96.0, 96.0)

## SkillController slot index this view mirrors.
var slot: int = 0
var _background: ColorRect
var _cooldown: ColorRect
var _glyph: Label
var _key: Label
var _cost: Label
var _timer: Label
var _charges: Label
var _has_cooldown: bool = false
var _empty: bool = false


func _init() -> void:
	custom_minimum_size = SLOT_SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS  # tooltips need hover events
	_background = _rect(Color(0.12, 0.13, 0.2, 0.85))
	_cooldown = _rect(Color(0.0, 0.0, 0.05, 0.7))
	_glyph = _label(32, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_key = _label(18, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)
	_cost = _label(18, HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_BOTTOM)
	_timer = _label(30, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_timer.label_settings.font_color = Color(1.0, 0.95, 0.7)
	_charges = _label(20, HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_TOP)
	_charges.label_settings.font_color = Color(1.0, 0.85, 0.35)


## `resource_delta` is the effective value (SkillController.get_resource_delta()).
func setup(skill: SkillDef, key_text: String, resource_color: Color, resource_delta: float, tooltip: String = "") -> void:
	_empty = false
	_background.color = Color(skill.hud_color.darkened(0.55), 0.9)
	_glyph.text = skill.hud_glyph
	_key.text = key_text
	_cost.label_settings.font_color = resource_color.lightened(0.3)
	if resource_delta < 0.0:
		_cost.text = str(roundi(-resource_delta))
	elif resource_delta > 0.0:
		_cost.text = "+%d" % roundi(resource_delta)
	else:
		_cost.text = ""
	tooltip_text = tooltip if tooltip != "" else "%s\n%s" % [skill.display_name, skill.description]
	# Spenders are gated by resource + attack speed only: no cooldown overlay at all.
	_has_cooldown = skill.cooldown > 0.0
	_cooldown.visible = _has_cooldown
	_timer.visible = false


## An unfilled hotbar slot (every class starts with 4 until the Job Web unlocks skills).
func setup_empty(key_text: String) -> void:
	_empty = true
	_background.color = Color(0.1, 0.1, 0.14, 0.55)
	_glyph.text = ""
	_key.text = key_text
	_cost.text = ""
	_charges.text = ""
	_cooldown.visible = false
	_timer.visible = false
	tooltip_text = "Empty slot: unlock a skill in the Job Web (K), then equip it here."


## Shows the available charge count only for skills with more than 1 charge.
func set_charges(current: int, maximum: int) -> void:
	if _empty:
		return
	_charges.text = str(current) if maximum > 1 else ""


func update_state(cooldown_ratio: float, cooldown_remaining: float, affordable: bool) -> void:
	if _empty:
		return
	var cooling: bool = _has_cooldown and cooldown_remaining > 0.0
	_cooldown.position = Vector2.ZERO
	_cooldown.size = Vector2(SLOT_SIZE.x, SLOT_SIZE.y * (clampf(cooldown_ratio, 0.0, 1.0) if cooling else 0.0))
	_timer.visible = cooling
	_glyph.visible = not cooling
	if cooling:
		_timer.text = "%.1f" % cooldown_remaining if cooldown_remaining < 10.0 else str(ceili(cooldown_remaining))
	modulate = Color.WHITE if affordable else Color(0.55, 0.55, 0.65)


func _rect(color: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = color
	rect.size = SLOT_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _label(font_size: int, h_align: HorizontalAlignment, v_align: VerticalAlignment) -> Label:
	var settings: LabelSettings = LabelSettings.new()
	settings.font_size = font_size
	settings.outline_size = 6
	settings.outline_color = Color(0.03, 0.03, 0.08)
	var label: Label = Label.new()
	label.label_settings = settings
	label.horizontal_alignment = h_align
	label.vertical_alignment = v_align
	label.position = Vector2(6.0, 4.0)
	label.size = SLOT_SIZE - Vector2(12.0, 8.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
