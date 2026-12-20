class_name ItemCell
extends Button
## One square inventory cell (bag, paper-doll slot, belt slot, storage, recipe).
## Click selects; double-click or right-click activates (equip, unequip, assign).

signal activated

const DEFAULT_SIZE: Vector2 = Vector2(104.0, 104.0)

var key: String = ""
var _style: StyleBoxFlat
var _border_color: Color = Color(0.3, 0.33, 0.45)
var _selected: bool = false
var _highlighted: bool = false


func _init() -> void:
	custom_minimum_size = DEFAULT_SIZE
	focus_mode = Control.FOCUS_NONE
	clip_text = true
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_size_override(&"font_size", 17)
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.1, 0.11, 0.16)
	_style.set_corner_radius_all(10)
	_style.set_content_margin_all(6.0)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, _style)
	_apply_style()


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null or not mouse.pressed:
		return
	if mouse.button_index == MOUSE_BUTTON_RIGHT or (mouse.button_index == MOUSE_BUTTON_LEFT and mouse.double_click):
		activated.emit()
		accept_event()


func set_empty(caption: String) -> void:
	text = caption
	add_theme_color_override(&"font_color", Color(0.45, 0.48, 0.58))
	_border_color = Color(0.25, 0.27, 0.36)
	_style.bg_color = Color(0.08, 0.09, 0.13)
	_apply_style()


func set_item(item: ItemInstance, caption: String = "") -> void:
	var color: Color = ItemInstance.get_rarity_color(item.rarity)
	var mw: String = " +%d" % item.masterwork_level if item.masterwork_level > 0 else ""
	text = "%s%s%s" % ["" if caption == "" else caption + "\n", ItemText.get_short_name(item), mw]
	add_theme_color_override(&"font_color", color)
	_border_color = color
	_style.bg_color = color.darkened(0.82)
	_apply_style()


func set_stack(stack_id: StringName, count: int) -> void:
	text = "%s\nx%d" % [ItemCatalog.get_stack_name(stack_id), count]
	var color: Color = Color(0.6, 0.85, 1.0) if ItemCatalog.is_potion(stack_id) else Color(0.92, 0.88, 0.75)
	var mat_def: MaterialDef = ItemCatalog.get_material(stack_id)
	if mat_def != null and mat_def.is_never_refunded():
		color = Color(0.45, 1.0, 0.6)
	add_theme_color_override(&"font_color", color)
	_border_color = color.darkened(0.3)
	_style.bg_color = Color(0.11, 0.12, 0.17)
	_apply_style()


func set_custom(caption: String, color: Color) -> void:
	text = caption
	add_theme_color_override(&"font_color", color)
	_border_color = color.darkened(0.2)
	_style.bg_color = color.darkened(0.85)
	_apply_style()


## Crafting-recipe cell: neutral name (rarity colors are for items only); a gold border
## and "CRAFTABLE" badge show when the materials and gold are in hand.
func set_recipe(caption: String, craftable: bool) -> void:
	text = ("%s\n★ CRAFTABLE" % caption) if craftable else caption
	add_theme_color_override(&"font_color", Color(1.0, 0.86, 0.3) if craftable else Color(0.85, 0.87, 0.95))
	_border_color = Color(1.0, 0.8, 0.2) if craftable else Color(0.3, 0.33, 0.45)
	_style.bg_color = Color(0.2, 0.17, 0.07) if craftable else Color(0.11, 0.12, 0.17)
	_apply_style()


func set_selected(selected: bool) -> void:
	_selected = selected
	_apply_style()


## Slot-match highlight: a cyan border marks every cell that fits the selected slot / item.
func set_highlighted(highlighted: bool) -> void:
	_highlighted = highlighted
	_apply_style()


## Marks a locked slot (Sort, Salvage and bulk actions skip it). Call after set_item / set_stack.
func set_locked(locked: bool) -> void:
	if locked:
		text = "[LOCK]\n" + text
		tooltip_text = "Locked: Sort and Salvage skip this slot"
	else:
		tooltip_text = ""


func _apply_style() -> void:
	if _selected:
		_style.border_color = Color(1.0, 0.92, 0.55)
	elif _highlighted:
		_style.border_color = Color(0.3, 0.95, 1.0)
	else:
		_style.border_color = _border_color
	_style.set_border_width_all(4 if _selected else (4 if _highlighted else 2))
