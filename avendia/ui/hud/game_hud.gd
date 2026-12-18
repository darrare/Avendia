class_name GameHud
extends CanvasLayer
## Ergonomic combat HUD: character plate (HP + class resource + buffs), a collapsible
## top bar of menu icons, and a PC skill bar that hides while touch controls show.

## Emitted by top-bar icons whose menu exists (e.g. &"skills").
signal menu_requested(menu_id: StringName)

## Top-bar menu icons. An entry in TOP_BAR_MENU_IDS opens a menu; the rest show a
## toast until their phase arrives.
const TOP_BAR_LABELS: Array[String] = ["BAG", "SKILLS", "GEAR", "MAP", "QUESTS", "ROSTER", "OPTIONS"]
const TOP_BAR_MENU_IDS: Array[StringName] = [&"bag", &"skills", &"gear", &"", &"", &"roster", &""]
const TOP_BAR_MESSAGES: Array[String] = [
	"",
	"",
	"",
	"World Map arrives in Phase 5A",
	"Quest Log arrives in Phase 5A",
	"",
	"Options menu: coming soon",
]
const ICON_SIZE: Vector2 = Vector2(96.0, 96.0)

var _player: Player
var _skills: SkillController
var _slot_views: Array[SkillSlotView] = []
var _icons_collapsed: bool = false
var _toast_tween: Tween
var _collapse_tween: Tween
var _belt_view: PotionBeltView
var _loot_feed: LootFeed

@onready var name_label: Label = %NameLabel
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_text: Label = %HpText
@onready var resource_bar: ProgressBar = %ResourceBar
@onready var resource_text: Label = %ResourceText
@onready var buff_label: Label = %BuffLabel
@onready var top_bar_icons: HBoxContainer = %TopBarIcons
@onready var collapse_button: Button = %CollapseButton
@onready var skill_bar: HBoxContainer = %SkillBar
@onready var toast_label: Label = %Toast


func _ready() -> void:
	toast_label.modulate.a = 0.0
	collapse_button.focus_mode = Control.FOCUS_NONE
	collapse_button.custom_minimum_size = ICON_SIZE
	collapse_button.pressed.connect(toggle_top_bar)
	for i: int in TOP_BAR_LABELS.size():
		var icon: Button = Button.new()
		icon.text = TOP_BAR_LABELS[i]
		icon.custom_minimum_size = ICON_SIZE
		icon.focus_mode = Control.FOCUS_NONE  # never steal Space/Enter from gameplay
		icon.add_theme_font_size_override("font_size", 18)
		if TOP_BAR_MENU_IDS[i] != &"":
			icon.pressed.connect(menu_requested.emit.bind(TOP_BAR_MENU_IDS[i]))
		else:
			icon.pressed.connect(show_toast.bind(TOP_BAR_MESSAGES[i]))
		top_bar_icons.add_child(icon)
	_update_collapse_label()
	_belt_view = PotionBeltView.new()
	_belt_view.position = Vector2(560.0, 24.0)
	add_child(_belt_view)
	_loot_feed = LootFeed.new()
	_loot_feed.position = Vector2(32.0, 330.0)
	_loot_feed.size = Vector2(620.0, 260.0)
	add_child(_loot_feed)
	AccountManager.loot_collected.connect(_loot_feed.add_line)
	AccountManager.loot_blocked.connect(show_toast)


func bind(player: Player, touch_controls: TouchControls) -> void:
	_player = player
	_skills = player.get_node(^"SkillController") as SkillController
	_skills.skills_rebuilt.connect(_rebuild_skill_bar)
	touch_controls.shown_changed.connect(_on_touch_controls_shown)
	_on_touch_controls_shown(touch_controls.is_shown())
	_rebuild_skill_bar()


func toggle_top_bar() -> void:
	_icons_collapsed = not _icons_collapsed
	if _collapse_tween != null and _collapse_tween.is_valid():
		_collapse_tween.kill()
	_collapse_tween = create_tween()
	if _icons_collapsed:
		_collapse_tween.tween_property(top_bar_icons, "modulate:a", 0.0, 0.12)
		_collapse_tween.tween_callback(top_bar_icons.hide)
	else:
		top_bar_icons.show()
		_collapse_tween.tween_property(top_bar_icons, "modulate:a", 1.0, 0.12)
	_update_collapse_label()


func is_top_bar_collapsed() -> bool:
	return _icons_collapsed


func show_toast(message: String) -> void:
	toast_label.text = message
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.4)


func _process(_delta: float) -> void:
	if _player == null or _player.combat == null:
		return
	var combat: PlayerCombatState = _player.combat
	hp_bar.max_value = combat.stats.max_hp
	hp_bar.value = combat.current_hp
	hp_text.text = "HP  %d / %d" % [combat.current_hp, combat.stats.max_hp]
	resource_bar.max_value = combat.get_max_resource()
	resource_bar.value = combat.current_resource
	resource_text.text = "%s  %d / %d" % [String(_player.class_def.resource_type).capitalize(), floori(combat.current_resource), roundi(combat.get_max_resource())]
	var buff_lines: PackedStringArray = PackedStringArray()
	for buff: TimedBuff in combat.buffs:
		buff_lines.append("%s  %.1fs" % [buff.display_name, buff.remaining])
	if combat.shield > 0.0:
		buff_lines.append("Aegis Shield  %d" % floori(combat.shield))
	buff_label.text = "\n".join(buff_lines)
	_belt_view.update_view(_player.character)
	for view: SkillSlotView in _slot_views:
		view.update_state(_skills.get_cooldown_ratio(view.slot), _skills.get_cooldown_remaining(view.slot), _skills.is_affordable(view.slot))
		view.set_charges(_skills.get_charges(view.slot), _skills.get_max_charges(view.slot))


func _rebuild_skill_bar() -> void:
	for view: SkillSlotView in _slot_views:
		view.queue_free()
	_slot_views.clear()
	if _player == null or _player.class_def == null:
		return
	var class_def: ClassJobDef = _player.class_def
	if not _player.combat.progression_changed.is_connected(_rebuild_skill_bar):
		_player.combat.progression_changed.connect(_rebuild_skill_bar)
	name_label.text = "%s  ·  %s  Lv.%d" % [_player.character.display_name, class_def.display_name, _player.character.level]
	_set_bar_color(resource_bar, class_def.resource_color)
	for slot: int in SkillController.SLOT_COUNT:
		var skill: SkillDef = _skills.get_skill(slot)
		if skill == null:
			continue
		var view: SkillSlotView = SkillSlotView.new()
		view.slot = slot
		view.setup(skill, _key_hint(SkillController.SLOT_ACTIONS[slot]), class_def.resource_color, _skills.get_resource_delta(slot))
		skill_bar.add_child(view)
		_slot_views.append(view)


func _on_touch_controls_shown(is_shown: bool) -> void:
	skill_bar.visible = not is_shown


func _update_collapse_label() -> void:
	collapse_button.text = "«" if _icons_collapsed else "»"
	collapse_button.tooltip_text = "Expand menu" if _icons_collapsed else "Collapse menu"


func _set_bar_color(bar: ProgressBar, color: Color) -> void:
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)


## First keyboard binding of an action, e.g. "J" for attack_basic.
func _key_hint(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.as_text_physical_keycode()
	return ""
