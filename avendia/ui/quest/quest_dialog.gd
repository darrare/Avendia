class_name QuestDialog
extends CanvasLayer
## Talking to a quest giver (NPC, station or the Bounty Board): shows what can be handed in,
## what is on offer and what is in progress. The dialog is also where Blue repeatables
## are turned in. An optional extra button opens the giver's own service (shop, cauldron).

signal open_changed(is_open: bool)
signal extra_action_pressed(giver_id: StringName)

var _giver_id: StringName = &""
var _extra_label: String = ""
var _title: Label
var _list: VBoxContainer
var _status: Label
var _extra_button: Button
var _refresh_queued: bool = false


func _ready() -> void:
	layer = 31
	visible = false
	_build_layout()
	AccountManager.quests_changed.connect(_queue_refresh)


func is_open() -> bool:
	return visible


## `extra_label` (e.g. "Browse Wares") adds a button that emits extra_action_pressed.
func open_for(giver_id: StringName, extra_label: String = "") -> void:
	_giver_id = giver_id
	_extra_label = extra_label
	_status.text = ""
	AccountManager.discover_offers(giver_id)
	visible = true
	_refresh()
	open_changed.emit(true)


func set_open(open_panel: bool) -> void:
	if visible == open_panel:
		return
	visible = open_panel
	open_changed.emit(open_panel)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interact")):
		set_open(false)
		get_viewport().set_input_as_handled()


func _queue_refresh() -> void:
	if _refresh_queued or not visible:
		return
	_refresh_queued = true
	_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	if not visible:
		return
	var account: AccountData = AccountManager.data
	var character: CharacterData = AccountManager.get_active_character()
	if character == null:
		return
	_title.text = QuestGiverRules.get_giver_name(_giver_id)
	for child: Node in _list.get_children():
		child.queue_free()
	var shown: int = 0
	var ready: Array[QuestDef] = QuestGiverRules.get_ready(_giver_id, account, character)
	for def: QuestDef in ready:
		_add_quest_card(def, "Turn In", account, character, QuestDef.get_type_color(def.quest_type))
		shown += 1
	for def: QuestDef in QuestGiverRules.get_offers(_giver_id, account, character):
		_add_quest_card(def, "Accept", account, character, Color(1.0, 0.6, 0.15))
		shown += 1
	for def: QuestDef in QuestGiverRules.get_in_progress(_giver_id, account, character):
		_add_quest_card(def, "", account, character, Color(0.7, 0.75, 0.9))
		shown += 1
	for def: QuestDef in QuestCatalog.get_by_giver(_giver_id):
		# Blue repeatables stay on the board even when they cannot be turned in yet.
		if def.quest_type == QuestDef.BLUE and not ready.has(def) and QuestRules.is_blue_available(def, account, character):
			_add_quest_card(def, "Turn In", account, character, Color(0.45, 0.7, 1.0))
			shown += 1
	if shown == 0:
		_list.add_child(UiKit.label(_idle_line(), 22, Color(0.75, 0.8, 0.9)))
	_extra_button.visible = _extra_label != ""
	_extra_button.text = _extra_label


func _idle_line() -> String:
	match _giver_id:
		&"npc_tobin":
			return "The pasture is looking better already. Come back when you have grown stronger!"
		&"npc_wren":
			return "The orchard whispers when you walk through it. Keep at it, adventurer."
		&"npc_hal":
			return "Come back when you have the Anvil unlocked and want to test your craft."
		&"npc_mira":
			return "Potions heal what rest cannot. Take a look at my wares!"
		&"npc_rowan":
			return "Something stirs at the end of the Hive Overlook... but not yet."
		&"npc_elm":
			return "The Grove Wardens thank you for your service."
		&"npc_z0_instructor":
			return "Take the east portal to the Slime Paddock when you are ready."
		&"npc_z0_healer":
			return "Slimes first, then the Quiet Clearing lies to the east."
		&"npc_z0_gatherer":
			return "Head east to Ascent Ridge when you have your fill of herbs, logs and ore."
		&"npc_z0_pathfinder":
			return "Climb to the top of the ridge: my Apprentice is waiting by the exit portal."
		&"npc_z0_apprentice":
			return "The Guardian's Hollow lies through the portal beside me."
		&"npc_z0_herald":
			return "Greenhollow Village awaits, hero."
	return "Nothing for you right now."


func _add_quest_card(def: QuestDef, action: String, account: AccountData, character: CharacterData, accent: Color) -> void:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.1, 0.11, 0.16), 10, 14.0)
	style.border_color = accent
	style.set_border_width_all(2)
	card.add_theme_stylebox_override(&"panel", style)
	_list.add_child(card)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	card.add_child(row)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override(&"separation", 4)
	row.add_child(info)
	info.add_child(UiKit.label("%s   Lv. %d" % [def.title, def.required_level], 26, accent))
	var desc: Label = UiKit.label(def.description, 18, Color(0.78, 0.82, 0.92))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	for i: int in def.objectives.size():
		var objective: QuestObjectiveDef = def.objectives[i]
		var current: int = QuestRules.get_current(def, i, account, character) if _has_progress(def, account, character) else 0
		var met: bool = current >= objective.target_count
		info.add_child(UiKit.label("%s %s  (%d/%d)" % ["✔" if met else "•", objective.description, current, objective.target_count], 18, Color(0.55, 1.0, 0.6) if met else Color(0.92, 0.94, 1.0)))
	info.add_child(UiKit.label(QuestRules.describe_rewards(def), 16, Color(1.0, 0.85, 0.4)))
	if action == "":
		return
	var button: Button = UiKit.button(action, 170.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if action == "Accept":
		button.pressed.connect(_on_accept.bind(def.id))
	else:
		button.disabled = not QuestRules.is_turn_in_ready(def, account, character) or def.coming_soon
		button.pressed.connect(_on_turn_in.bind(def.id))
	row.add_child(button)


func _has_progress(def: QuestDef, account: AccountData, character: CharacterData) -> bool:
	return def.quest_type == QuestDef.BLUE or QuestRules.is_active(def, account, character)


func _on_accept(quest_id: StringName) -> void:
	var reason: String = AccountManager.accept_quest(quest_id)
	_status.text = "Quest accepted!" if reason == "" else reason
	_refresh()


func _on_turn_in(quest_id: StringName) -> void:
	var reason: String = AccountManager.turn_in_quest(quest_id)
	_status.text = "Quest complete!" if reason == "" else reason
	_refresh()


func _build_layout() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 320.0
	panel.offset_top = 70.0
	panel.offset_right = -320.0
	panel.offset_bottom = -70.0
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.06, 0.07, 0.11, 0.97), 16, 22.0)
	style.border_color = Color(0.35, 0.38, 0.5)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 12)
	panel.add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	root.add_child(header)
	_title = UiKit.label("", 32, Color(1.0, 0.9, 0.62))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_extra_button = UiKit.button("", 260.0)
	_extra_button.pressed.connect(func() -> void:
		var giver: StringName = _giver_id
		set_open(false)
		extra_action_pressed.emit(giver))
	header.add_child(_extra_button)
	var close_button: Button = UiKit.button("Close\n(Esc)", 130.0)
	close_button.pressed.connect(set_open.bind(false))
	header.add_child(close_button)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 10)
	scroll.add_child(_list)
	_status = UiKit.label("", 22, Color(0.55, 1.0, 0.6))
	root.add_child(_status)
