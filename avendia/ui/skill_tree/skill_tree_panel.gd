class_name SkillTreePanel
extends CanvasLayer
## Job Web window for the controlled character: 3 job tabs (1st / 2nd / 3rd Job) over the
## data-driven SkillTreeCanvas web, a details pane (Learn / Refund, live tooltip), the 4-slot
## hotbar strip (equip unlocked skills), free Reset, and the 2 Spec Loadout buttons. Respec
## actions (refund, reset, loadout swap, hotbar changes) lock while Player.boss_fight_active;
## learning with unspent points never locks.

signal open_changed(is_open: bool)

const BUTTON_HEIGHT: float = 96.0
const DETAILS_WIDTH: float = 420.0

var _player: Player
var _selected_id: StringName = &""
var _built_for: ClassJobDef
var _built_tab: int = 0
var _tab: int = 1
var _tab_buttons: Array[Button] = []
var _hotbar_buttons: Array[Button] = []

var _title: Label
var _points: Label
var _lock_banner: Label
var _loadout_buttons: Array[Button] = []
var _reset_button: Button
var _canvas: SkillTreeCanvas
var _view: SkillTreeViewport
var _detail_name: Label
var _detail_meta: Label
var _detail_body: Label
var _detail_status: Label
var _learn_button: Button
var _refund_button: Button


func _ready() -> void:
	layer = 30
	visible = false
	_build_layout()


func bind(player: Player) -> void:
	_player = player
	player.character_changed.connect(_on_character_changed)
	player.boss_fight_changed.connect(func(_active: bool) -> void: _refresh())
	_on_character_changed()


func is_open() -> bool:
	return visible


func toggle() -> void:
	set_open(not visible)


func set_open(open: bool) -> void:
	if visible == open:
		return
	visible = open
	if open:
		_refresh()
	open_changed.emit(open)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_skill_tree"):
		if visible or AccountManager.has_flag(UnlockFlags.SKILL_TREE):
			toggle()
		else:
			AccountManager.notify_blocked("The Skill Tree unlocks after \"Welcome to Greenhollow\"")
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


# --- Actions ---------------------------------------------------------------------

func learn(node_id: StringName) -> SkillTreeRules.Result:
	_selected_id = node_id
	var result: SkillTreeRules.Result = _player.combat.learn_node(node_id)
	_after_action(result)
	return result


func refund(node_id: StringName) -> SkillTreeRules.Result:
	_selected_id = node_id
	var result: SkillTreeRules.Result = _player.combat.refund_node(node_id, _player.boss_fight_active)
	_after_action(result)
	return result


func reset_spec() -> SkillTreeRules.Result:
	var result: SkillTreeRules.Result = _player.combat.reset_active_loadout(_player.boss_fight_active)
	_after_action(result)
	return result


func select_tab(tab: int) -> void:
	_tab = clampi(tab, 1, SkillTreeRules.JOB_TABS)
	_selected_id = &""
	_refresh()


## Equips the selected (unlocked) active skill on a hotbar slot 1..4; with no active skill
## selected it clears that slot instead.
func press_hotbar_slot(slot: int) -> SkillTreeRules.Result:
	var combat: PlayerCombatState = _player.combat
	var node: SkillNodeDef = SkillTreeRules.find_node(combat.class_def, _selected_id)
	var result: SkillTreeRules.Result
	if node != null and node.node_type == SkillNodeDef.ACTIVE_SKILL:
		result = combat.equip_skill(node.unlocks_skill_id, slot, _player.boss_fight_active)
	else:
		result = combat.unequip_skill(slot, _player.boss_fight_active)
	_after_action(result)
	return result


func select_loadout(index: int) -> SkillTreeRules.Result:
	var result: SkillTreeRules.Result = _player.combat.switch_loadout(index, _player.boss_fight_active)
	_after_action(result)
	return result


func _after_action(result: SkillTreeRules.Result) -> void:
	_refresh()
	if result != SkillTreeRules.Result.OK:
		_detail_status.text = SkillTreeRules.describe(result)


# --- Refresh -----------------------------------------------------------------------

func _on_character_changed() -> void:
	_selected_id = &""
	if _player.combat != null and not _player.combat.progression_changed.is_connected(_refresh):
		_player.combat.progression_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if _player == null or _player.combat == null or _canvas == null:
		return
	var combat: PlayerCombatState = _player.combat
	var character: CharacterData = combat.character
	var class_def: ClassJobDef = combat.class_def
	if _built_for != class_def or _built_tab != _tab:
		_built_for = class_def
		_built_tab = _tab
		_canvas.build(class_def, _tab)
		_view.reset_view()
	var loadout: SpecLoadout = character.get_active_loadout()
	var locked: bool = _player.boss_fight_active
	_title.text = "%s  ·  %s Skill Tree" % [character.display_name, class_def.display_name]
	_points.text = "Skill Points  %d / %d" % [character.get_unspent_skill_points(), character.get_total_skill_points()]
	_lock_banner.visible = locked

	for i: int in _loadout_buttons.size():
		var spec: SpecLoadout = character.spec_loadouts[i]
		var button: Button = _loadout_buttons[i]
		var active: bool = i == character.active_loadout_index
		button.text = "%s%s\n%d pts" % ["> " if active else "", spec.display_name, spec.get_spent_points()]
		button.disabled = locked and not active
		button.modulate = Color.WHITE if active else Color(0.72, 0.74, 0.82)
	_reset_button.disabled = locked or loadout.get_spent_points() == 0

	_canvas.set_ranks(loadout.ranks)
	for node_id: StringName in _canvas.buttons:
		var button: SkillTreeNodeButton = _canvas.buttons[node_id]
		button.set_state(_get_state(class_def, character, loadout, button.node_def), SkillTreeRules.get_effective_rank(loadout, button.node_def), node_id == _selected_id)
		button.tooltip_text = _node_tooltip(button.node_def)
	_refresh_tabs(class_def, character, loadout)
	_refresh_hotbar(class_def, loadout, locked)
	_refresh_details(class_def, character, loadout, locked)


func _refresh_tabs(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout) -> void:
	for i: int in _tab_buttons.size():
		var tier: int = i + 1
		var unlocked: bool = SkillTreeRules.is_tab_unlocked(class_def, character, loadout, tier)
		var requirement: Vector2i = SkillTreeRules.get_tab_requirement(tier)
		var label: String = ["1st Job", "2nd Job", "3rd Job"][i]
		_tab_buttons[i].text = "%s\n%d pts" % [label, SkillTreeRules.get_spent_in_tier(class_def, loadout, tier)] if unlocked else "%s\nLv.%d + %d pts" % [label, requirement.x, requirement.y]
		_tab_buttons[i].modulate = Color.WHITE if tier == _tab else (Color(0.78, 0.8, 0.9) if unlocked else Color(0.55, 0.57, 0.65))


func _refresh_hotbar(class_def: ClassJobDef, loadout: SpecLoadout, locked: bool) -> void:
	for i: int in _hotbar_buttons.size():
		var slot: int = i + 1
		var skill: SkillDef = class_def.find_skill(loadout.get_equipped(slot))
		_hotbar_buttons[i].text = "%s\n%s" % [_slot_key(slot), skill.display_name if skill != null else "(empty)"]
		_hotbar_buttons[i].disabled = locked


func _slot_key(slot: int) -> String:
	for event: InputEvent in InputMap.action_get_events(SkillController.SLOT_ACTIONS[slot]):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.as_text_physical_keycode()
	return "Slot %d" % slot


## Live tooltip: skills show cost / cooldown / hitbox / min-max damage; modifiers and milestones
## show their text plus the live damage of the skill they upgrade.
func _node_tooltip(node: SkillNodeDef) -> String:
	var combat: PlayerCombatState = _player.combat
	var skill_id: StringName = node.unlocks_skill_id if node.unlocks_skill_id != &"" else node.target_skill_id
	var skill: SkillDef = combat.class_def.find_skill(skill_id)
	if node.is_active_skill() and skill != null:
		return SkillTooltip.build(skill, combat)
	var text: String = "%s\n%s" % [node.display_name, node.description]
	if node.is_modifier() and skill != null and skill.damage_coeff > 0.0:
		text += "\n\n%s: %s" % [skill.display_name, SkillTooltip.damage_line(skill, combat)]
	return text


func _get_state(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout, node: SkillNodeDef) -> SkillTreeNodeButton.State:
	var rank: int = SkillTreeRules.get_effective_rank(loadout, node)
	if rank >= node.max_rank:
		return SkillTreeNodeButton.State.MAXED
	if rank > 0:
		return SkillTreeNodeButton.State.PARTIAL
	match SkillTreeRules.can_rank_up(class_def, character, loadout, node.id):
		SkillTreeRules.Result.OK:
			return SkillTreeNodeButton.State.AVAILABLE
		SkillTreeRules.Result.EXCLUSIVE_LOCKED:
			return SkillTreeNodeButton.State.EXCLUSIVE_LOCKED
	return SkillTreeNodeButton.State.UNAVAILABLE


func _refresh_details(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout, locked: bool) -> void:
	var node: SkillNodeDef = SkillTreeRules.find_node(class_def, _selected_id)
	if node == null:
		_detail_name.text = "Select a node"
		_detail_meta.text = ""
		_detail_body.text = "Every node costs 1 point. Unlock a skill, then pick 1 of its 3 exclusive modifiers.\nEquip learned skills on the 4 hotbar slots below (select the skill, then press a slot).\n\nRespecs, hotbar swaps and loadout swaps are free outside boss fights."
		_detail_status.text = ""
		_learn_button.disabled = true
		_refund_button.disabled = true
		return
	var rank: int = SkillTreeRules.get_effective_rank(loadout, node)
	_detail_name.text = node.display_name
	var skill: SkillDef = _canvas.get_skill(node.target_skill_id)
	var kind: String = "Stat Bridge"
	match node.node_type:
		SkillNodeDef.ROOT_SKILL:
			kind = "Free Basic Skill"
		SkillNodeDef.ACTIVE_SKILL:
			kind = "Active Skill  -  equip it on the hotbar below"
		SkillNodeDef.MODIFIER:
			kind = ("Modifier  -  %s  -  pick 1 of 3" % skill.display_name) if skill != null else "Modifier"
		SkillNodeDef.MILESTONE:
			kind = "Milestone Keystone  -  trade-off"
	_detail_meta.text = "%s\n%s  -  1 point" % [kind, "Learned" if rank > 0 else "Not learned"]
	_detail_body.text = _node_tooltip(node)
	var learn_result: SkillTreeRules.Result = SkillTreeRules.can_rank_up(class_def, character, loadout, node.id)
	var refund_result: SkillTreeRules.Result = SkillTreeRules.can_rank_down(class_def, loadout, node.id, locked)
	_learn_button.disabled = learn_result != SkillTreeRules.Result.OK
	_refund_button.disabled = refund_result != SkillTreeRules.Result.OK
	if learn_result == SkillTreeRules.Result.EXCLUSIVE_LOCKED:
		var blocker: SkillNodeDef = SkillTreeRules.get_exclusive_blocker(class_def, loadout, node)
		_detail_status.text = "Locked by %s. Refund it to switch." % blocker.display_name
	elif learn_result != SkillTreeRules.Result.OK and learn_result != SkillTreeRules.Result.MAXED:
		_detail_status.text = SkillTreeRules.describe(learn_result)
	elif rank > 0 and refund_result == SkillTreeRules.Result.RESPEC_LOCKED:
		_detail_status.text = SkillTreeRules.describe(refund_result)
	else:
		_detail_status.text = ""


# --- Layout ------------------------------------------------------------------------

func _build_layout() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 60.0
	panel.offset_top = 50.0
	panel.offset_right = -60.0
	panel.offset_bottom = -50.0
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.11, 0.96)
	style.border_color = Color(0.35, 0.38, 0.5)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(22.0)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root.add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	_title = _label(34, Color(1.0, 0.9, 0.62))
	titles.add_child(_title)
	_points = _label(24, Color(0.8, 0.9, 1.0))
	titles.add_child(_points)
	for i: int in CharacterData.SPEC_LOADOUT_SLOTS:
		var spec_button: Button = _button("", 170.0)
		spec_button.pressed.connect(select_loadout.bind(i))
		header.add_child(spec_button)
		_loadout_buttons.append(spec_button)
	_reset_button = _button("Reset Spec\n(Free)", 170.0)
	_reset_button.pressed.connect(reset_spec)
	header.add_child(_reset_button)
	var close_button: Button = _button("Close\n(K)", 130.0)
	close_button.pressed.connect(set_open.bind(false))
	header.add_child(close_button)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	root.add_child(tabs)
	for i: int in SkillTreeRules.JOB_TABS:
		var tab_button: Button = _button("", 230.0)
		tab_button.pressed.connect(select_tab.bind(i + 1))
		tabs.add_child(tab_button)
		_tab_buttons.append(tab_button)

	_lock_banner = _label(22, Color(1.0, 0.55, 0.45))
	_lock_banner.text = "Boss fight in progress: refunds, resets and spec swaps are locked."
	root.add_child(_lock_banner)

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)

	_view = SkillTreeViewport.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_view)
	_canvas = SkillTreeCanvas.new()
	_canvas.node_selected.connect(_on_node_selected)
	_canvas.learn_requested.connect(learn)
	_canvas.refund_requested.connect(refund)
	_view.set_canvas(_canvas)

	var details: VBoxContainer = VBoxContainer.new()
	details.custom_minimum_size = Vector2(DETAILS_WIDTH, 0.0)
	details.add_theme_constant_override("separation", 12)
	body.add_child(details)
	_detail_name = _label(30, Color(1.0, 0.9, 0.62))
	details.add_child(_detail_name)
	_detail_meta = _label(20, Color(0.7, 0.75, 0.88))
	details.add_child(_detail_meta)
	_detail_body = _label(22, Color(0.92, 0.93, 0.97))
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(_detail_body)
	_detail_status = _label(20, Color(1.0, 0.6, 0.5))
	details.add_child(_detail_status)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	details.add_child(actions)
	_learn_button = _button("Learn  +1", 0.0)
	_learn_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_learn_button.pressed.connect(func() -> void: learn(_selected_id))
	actions.add_child(_learn_button)
	_refund_button = _button("Refund  -1", 0.0)
	_refund_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refund_button.pressed.connect(func() -> void: refund(_selected_id))
	actions.add_child(_refund_button)
	var hotbar_title: Label = _label(18, Color(0.75, 0.8, 0.95))
	hotbar_title.text = "Hotbar (Basic skill is always on Shift)"
	details.add_child(hotbar_title)
	var hotbar: GridContainer = GridContainer.new()
	hotbar.columns = 2
	hotbar.add_theme_constant_override("h_separation", 10)
	hotbar.add_theme_constant_override("v_separation", 10)
	details.add_child(hotbar)
	for slot: int in range(1, SpecLoadout.HOTBAR_SLOTS):
		var slot_button: Button = _button("", 0.0)
		slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_button.pressed.connect(press_hotbar_slot.bind(slot))
		hotbar.add_child(slot_button)
		_hotbar_buttons.append(slot_button)
	var hint: Label = _label(16, Color(0.6, 0.63, 0.72))
	hint.text = "PC: double-click a node to learn, right-click to refund. Select an active skill, then press a hotbar slot to equip; press a slot with no skill selected to clear it."
	details.add_child(hint)


func _on_node_selected(node_id: StringName) -> void:
	_selected_id = node_id
	_refresh()


func _label(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Every button is at least 96 px tall (touch-friendly) and never takes focus.
func _button(text: String, width: float) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, BUTTON_HEIGHT)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 20)
	return button
