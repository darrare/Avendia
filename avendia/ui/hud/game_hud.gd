class_name GameHud
extends CanvasLayer
## Ergonomic combat HUD: character plate (HP + class resource + buffs), a collapsible
## top bar of menu icons, and a PC skill bar that hides while touch controls show.

## Emitted by top-bar icons whose menu exists (e.g. &"skills").
signal menu_requested(menu_id: StringName)

## Top-bar menu icons. An entry in TOP_BAR_MENU_IDS opens a menu; the rest show a
## toast until their phase arrives.
const TOP_BAR_LABELS: Array[String] = ["BAG", "SKILLS", "GEAR", "MAP", "QUESTS", "ROSTER", "OPTIONS"]
const TOP_BAR_MENU_IDS: Array[StringName] = [&"bag", &"skills", &"gear", &"map", &"quests", &"roster", &""]
const TOP_BAR_MESSAGES: Array[String] = ["", "", "", "", "", "", "Options menu: coming soon"]
## Orange-quest unlock flag guarding each top-bar icon (&"" = always shown).
const TOP_BAR_FLAGS: Array[StringName] = [UnlockFlags.BAG, UnlockFlags.SKILL_TREE, UnlockFlags.BAG, UnlockFlags.WORLD_MAP, &"", &"", &""]
const ICON_SIZE: Vector2 = Vector2(96.0, 96.0)

var _player: Player
var _skills: SkillController
var _slot_views: Array[SkillSlotView] = []
var _icons_collapsed: bool = false
var _toast_tween: Tween
var _collapse_tween: Tween
var _belt_view: PotionBeltView
var _heal_button: Button
var _loot_feed: LootFeed
var _auto_panel: AutoModePanel
var _banner: OfflineSummaryBanner
var _exp_bar: ProgressBar
var _exp_text: Label
var _icon_buttons: Array[Button] = []
var _tracker: QuestTracker
var _map_banner: Label
var _banner_tween: Tween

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
		_icon_buttons.append(icon)
	_update_collapse_label()
	_belt_view = PotionBeltView.new()
	_belt_view.position = Vector2(560.0, 24.0)
	add_child(_belt_view)
	_heal_button = UiKit.button("", 190.0)
	_heal_button.position = Vector2(1048.0, 24.0)
	_heal_button.custom_minimum_size = Vector2(190.0, 64.0)
	_heal_button.focus_mode = Control.FOCUS_NONE
	_heal_button.visible = false
	_heal_button.pressed.connect(quick_heal)
	add_child(_heal_button)
	_loot_feed = LootFeed.new()
	_loot_feed.position = Vector2(32.0, 330.0)
	_loot_feed.size = Vector2(620.0, 260.0)
	add_child(_loot_feed)
	AccountManager.loot_collected.connect(_loot_feed.add_line)
	AccountManager.loot_blocked.connect(show_toast)
	_build_exp_bar()
	_auto_panel = AutoModePanel.new()
	add_child(_auto_panel)
	_auto_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_banner = OfflineSummaryBanner.new()
	add_child(_banner)
	_tracker = QuestTracker.new()
	_tracker.position = Vector2(560.0, 100.0)
	add_child(_tracker)
	_map_banner = UiKit.label("", 54, Color(1.0, 0.95, 0.7))
	_map_banner.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.1))
	_map_banner.add_theme_constant_override(&"outline_size", 12)
	_map_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 330)
	_map_banner.custom_minimum_size = Vector2(1000.0, 80.0)
	_map_banner.position.x = 460.0
	_map_banner.modulate.a = 0.0
	add_child(_map_banner)
	AccountManager.unlocks_changed.connect(_on_unlocks_changed)


func bind(player: Player, touch_controls: TouchControls) -> void:
	_player = player
	_skills = player.get_node(^"SkillController") as SkillController
	_skills.skills_rebuilt.connect(_rebuild_skill_bar)
	touch_controls.shown_changed.connect(_on_touch_controls_shown)
	_on_touch_controls_shown(touch_controls.is_shown())
	_auto_panel.bind(player.auto_controller)
	_tracker.bind(player)
	_rebuild_skill_bar()
	_on_unlocks_changed()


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


## Offline "Welcome back" summary (shown together with the Loot Fountain).
func show_offline_report(report: OfflineReport) -> void:
	_banner.present(report)


## Drinks a Healing Draught from the belt (H key / HUD button).
func quick_heal() -> void:
	if _player == null or _player.combat == null or _player.controls_locked:
		return
	if not _player.combat.has_heal_potion():
		show_toast("Put Healing Draughts on your Auto-Potion Belt (brew them at the Cauldron)")
	elif not _player.combat.use_heal_potion():
		show_toast("Healing Draught not ready")


## Large map-name banner shown on arrival.
func show_map_banner(map: MapDef) -> void:
	_map_banner.text = "%s\n%s" % [map.display_name, map.level_range] if map.level_range != "" else map.display_name
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_map_banner.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_interval(1.8)
	_banner_tween.tween_property(_map_banner, "modulate:a", 0.0, 0.8)


## Reveals HUD pieces as Orange quests unlock them.
func _on_unlocks_changed() -> void:
	for i: int in _icon_buttons.size():
		_icon_buttons[i].visible = AccountManager.has_flag(TOP_BAR_FLAGS[i])
	_belt_view.visible = AccountManager.has_flag(UnlockFlags.POTION_BELT)
	_auto_panel.visible = AccountManager.has_flag(UnlockFlags.AUTO_MODE)
	if _player != null and _player.class_def != null:
		_rebuild_skill_bar()


func show_toast(message: String, hold_seconds: float = 1.6) -> void:
	toast_label.text = message
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(hold_seconds)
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
	_belt_view.update_view(_player.character, combat)
	_heal_button.visible = _belt_view.visible and combat.has_heal_potion()
	if _heal_button.visible:
		_heal_button.text = "Heal (H) x%d" % combat.get_heal_potion_count()
	_update_exp_bar()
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
	if not _player.combat.stats_changed.is_connected(_refresh_skill_tooltips):
		_player.combat.stats_changed.connect(_refresh_skill_tooltips)
	if not _player.combat.experience_changed.is_connected(_on_experience_changed):
		_player.combat.experience_changed.connect(_on_experience_changed)
	name_label.text = "%s  ·  %s  Lv.%d" % [_player.character.display_name, class_def.display_name, _player.character.level]
	_set_bar_color(resource_bar, class_def.resource_color)
	for slot: int in SkillController.SLOT_COUNT:
		var skill: SkillDef = _skills.get_skill(slot)
		var view: SkillSlotView = SkillSlotView.new()
		view.slot = slot
		if skill == null:
			view.setup_empty(_key_hint(SkillController.SLOT_ACTIONS[slot]))
		else:
			view.setup(skill, _key_hint(SkillController.SLOT_ACTIONS[slot]), class_def.resource_color, _skills.get_resource_delta(slot), SkillTooltip.build(skill, _player.combat))
		skill_bar.add_child(view)
		_slot_views.append(view)


## Keeps the live min / max damage in every hotbar tooltip current (gear, buffs, stat points).
func _refresh_skill_tooltips() -> void:
	if _player == null or _player.combat == null:
		return
	for view: SkillSlotView in _slot_views:
		var skill: SkillDef = _skills.get_skill(view.slot)
		if skill != null:
			view.tooltip_text = SkillTooltip.build(skill, _player.combat)


func _build_exp_bar() -> void:
	var rows: VBoxContainer = resource_bar.get_parent() as VBoxContainer
	_exp_bar = ProgressBar.new()
	_exp_bar.custom_minimum_size = Vector2(0.0, 16.0)
	_exp_bar.show_percentage = false
	_exp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exp_bar.add_theme_stylebox_override(&"background", UiKit.panel_style(Color(0.02, 0.02, 0.05, 0.9), 6, 0.0))
	_exp_bar.add_theme_stylebox_override(&"fill", UiKit.panel_style(Color(0.95, 0.8, 0.3), 6, 0.0))
	_exp_text = UiKit.label("", 13, Color.WHITE)
	_exp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_exp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_exp_bar.add_child(_exp_text)
	rows.add_child(_exp_bar)


func _update_exp_bar() -> void:
	var character: CharacterData = _player.character
	var needed: int = ExperienceRules.exp_to_next(character.level)
	_exp_bar.max_value = float(needed)
	_exp_bar.value = float(character.experience)
	_exp_text.text = "EXP  %d / %d" % [character.experience, needed]


func _on_experience_changed(levels_gained: int) -> void:
	if levels_gained > 0:
		show_toast("Level Up!  Lv.%d  (+%d Skill Point%s, +%d Stat Points, K: Skill Tree)" % [_player.character.level, levels_gained, "" if levels_gained == 1 else "s", levels_gained * CombatCalculator.CORE_POINTS_PER_LEVEL])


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
