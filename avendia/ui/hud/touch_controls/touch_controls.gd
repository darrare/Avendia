class_name TouchControls
extends CanvasLayer
## Mobile combat controls: TouchJoystick (left thumb) + 5-button TouchScreenButton
## thumb arc (Basic Attack + Skills 1-4) and a Jump button (right thumb).
## TouchScreenButtons (not Control Buttons) keep true multi-touch with thumb sliding.
## Every hitbox is >= 96x96 px at 1920x1080. Auto-shows on touchscreens, F1 toggles
## it on PC for debugging, and it hides while Auto Mode is active (Phase 4B hook).

signal shown_changed(is_shown: bool)

const DESIGN_SIZE: Vector2 = Vector2(1920.0, 1080.0)
const MIN_HITBOX_SIZE: float = 96.0

## Force visible on non-touch devices (PC debug). Toggled by debug_toggle_touch_controls.
@export var debug_force_visible: bool = false

var _skills: SkillController
var _auto_mode_active: bool = false
var _menu_open: bool = false
var _slot_buttons: Array[TouchScreenButton] = []
var _right_cluster: Array[TouchScreenButton] = []
var _right_offsets: Array[Vector2] = []
var _joystick_offset: Vector2 = Vector2.ZERO
var _heal_button: TouchScreenButton

@onready var joystick: TouchJoystick = $Joystick
@onready var jump_button: TouchScreenButton = $Jump


func _ready() -> void:
	_slot_buttons = [$Basic as TouchScreenButton, $Skill1 as TouchScreenButton, $Skill2 as TouchScreenButton, $Skill3 as TouchScreenButton, $Skill4 as TouchScreenButton]
	_right_cluster = _slot_buttons.duplicate()
	_right_cluster.append(jump_button)
	# Quick-heal (Healing Draught on the belt): a duplicate of the Jump button above it.
	_heal_button = jump_button.duplicate() as TouchScreenButton
	_heal_button.name = "Heal"
	_heal_button.action = "quick_heal"
	_heal_button.position = jump_button.position + Vector2(0.0, -150.0)
	add_child(_heal_button)
	_right_cluster.append(_heal_button)
	# Authored positions are for 1920x1080: remember them relative to the anchoring corner.
	for button: TouchScreenButton in _right_cluster:
		_right_offsets.append(button.position - DESIGN_SIZE)
		_assert_min_size(button)
		var visuals: TouchButtonVisuals = _get_visuals(button)
		button.pressed.connect(visuals.set_pressed.bind(true))
		button.released.connect(visuals.set_pressed.bind(false))
	_joystick_offset = Vector2(joystick.position.x, joystick.position.y - DESIGN_SIZE.y)
	get_viewport().size_changed.connect(_layout)
	AccountManager.unlocks_changed.connect(_refresh_glyphs)
	var heal_visuals: TouchButtonVisuals = _get_visuals(_heal_button)
	heal_visuals.set_glyph("HEAL", Color(0.3, 0.7, 0.4))
	heal_visuals.set_has_cooldown(false)
	_layout()
	_refresh_visibility()


func bind_skills(skills: SkillController) -> void:
	_skills = skills
	_skills.skills_rebuilt.connect(_refresh_glyphs)
	_refresh_glyphs()


func set_auto_mode_active(active: bool) -> void:
	_auto_mode_active = active
	_refresh_visibility()


## Full-screen menus (skill tree) hide the controls so taps can't cast skills.
func set_menu_open(open: bool) -> void:
	_menu_open = open
	_refresh_visibility()


func is_shown() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle_touch_controls"):
		debug_force_visible = not debug_force_visible
		_refresh_visibility()


func _process(_delta: float) -> void:
	if not visible or _skills == null:
		return
	var combat: PlayerCombatState = _skills.player.combat if _skills.player != null else null
	_heal_button.visible = combat != null and combat.has_heal_potion()
	for slot: int in _slot_buttons.size():
		var visuals: TouchButtonVisuals = _get_visuals(_slot_buttons[slot])
		visuals.set_cooldown(_skills.get_cooldown_ratio(slot), _skills.get_cooldown_remaining(slot))
		visuals.set_available(_skills.is_affordable(slot))


func _refresh_visibility() -> void:
	var should_show: bool = (is_touch_device() or debug_force_visible) and not _auto_mode_active and not _menu_open
	if not should_show:
		joystick.release()
	if visible != should_show:
		visible = should_show
		shown_changed.emit(should_show)


## Real touch platforms only. DisplayServer.is_touchscreen_available() is not used
## because it also reports true on PC when emulate_touch_from_mouse is enabled
## (which we keep on so the controls can be clicked while debugging).
static func is_touch_device() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func _refresh_glyphs() -> void:
	if _skills == null:
		return
	for slot: int in _slot_buttons.size():
		_slot_buttons[slot].visible = AccountManager.is_skill_slot_unlocked(slot)
		var skill: SkillDef = _skills.get_skill(slot)
		if skill != null:
			var visuals: TouchButtonVisuals = _get_visuals(_slot_buttons[slot])
			visuals.set_glyph(skill.hud_glyph, skill.hud_color)
			visuals.set_has_cooldown(skill.cooldown > 0.0)


func _layout() -> void:
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	joystick.position = Vector2(_joystick_offset.x, view_size.y + _joystick_offset.y)
	for i: int in _right_cluster.size():
		_right_cluster[i].position = view_size + _right_offsets[i]


func _get_visuals(button: TouchScreenButton) -> TouchButtonVisuals:
	return button.get_node(^"Visuals") as TouchButtonVisuals


func _assert_min_size(button: TouchScreenButton) -> void:
	var circle: CircleShape2D = button.shape as CircleShape2D
	var rect: RectangleShape2D = button.shape as RectangleShape2D
	var size: float = 0.0
	if circle != null:
		size = circle.radius * 2.0
	elif rect != null:
		size = minf(rect.size.x, rect.size.y)
	if size < MIN_HITBOX_SIZE:
		push_warning("TouchControls: '%s' hitbox is %.0f px (< %.0f px minimum)." % [button.name, size, MIN_HITBOX_SIZE])
