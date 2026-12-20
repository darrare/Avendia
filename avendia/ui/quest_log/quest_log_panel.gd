class_name QuestLogPanel
extends CanvasLayer
## Quest Log (L / QUESTS icon). Lists only quests the player has heard about: Orange
## (account-wide), Teal chains (account-wide, give every hero a skill point), Yellow
## (per character) and Blue repeatables. Quests are accepted and handed in at their
## NPC (see QuestDialog); this panel only tracks them.

signal open_changed(is_open: bool)

const ORANGE_COLOR: Color = Color(1.0, 0.62, 0.2)
const YELLOW_COLOR: Color = Color(1.0, 0.9, 0.3)
const BLUE_COLOR: Color = Color(0.45, 0.7, 1.0)
const TEAL_COLOR: Color = Color(0.25, 0.85, 0.8)

var _player: Player
var _list: VBoxContainer
var _status: Label
var _title: Label
var _refresh_queued: bool = false
var _timer: float = 0.0


func _ready() -> void:
	layer = 30
	visible = false
	_build_layout()
	AccountManager.quests_changed.connect(_queue_refresh)
	AccountManager.account_changed.connect(_queue_refresh)


func bind(player: Player) -> void:
	_player = player
	player.character_changed.connect(_queue_refresh)


func is_open() -> bool:
	return visible


func toggle() -> void:
	set_open(not visible)


func open() -> void:
	set_open(true)


func set_open(open_panel: bool) -> void:
	if visible == open_panel:
		return
	visible = open_panel
	if open_panel:
		_status.text = ""
		_refresh()
	open_changed.emit(open_panel)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.6
		_refresh()


func _queue_refresh() -> void:
	if _refresh_queued or not visible:
		return
	_refresh_queued = true
	_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	var character: CharacterData = _player.character if _player != null else null
	if character == null or not visible:
		return
	var account: AccountData = AccountManager.data
	_title.text = "Quest Log · %s Lv.%d" % [character.display_name, character.level]
	for child: Node in _list.get_children():
		child.queue_free()
	var next_hint: Dictionary = QuestGiverRules.get_next_hint(account, character)
	if not next_hint.is_empty():
		_list.add_child(UiKit.label("Next: %s" % str(next_hint.get("text", "")), 20, Color(1.0, 0.85, 0.4)))
	var sections: Array[Array] = [
		[QuestDef.ORANGE, "Orange · Main Story (account-wide)", ORANGE_COLOR],
		[QuestDef.TEAL, "Teal · Grove Warden Chain (account-wide: +1 Skill Point for every hero)", TEAL_COLOR],
		[QuestDef.YELLOW, "Yellow · Side Quests (one-time, this character)", YELLOW_COLOR],
		[QuestDef.BLUE, "Blue · Bounty Board (repeatable, turn in any time)", BLUE_COLOR],
	]
	var any_shown: bool = false
	for section: Array in sections:
		var entries: Array[QuestDef] = []
		for def: QuestDef in QuestCatalog.get_by_type(section[0] as StringName):
			if QuestRules.is_discovered(def, account, character):
				entries.append(def)
		if entries.is_empty():
			continue
		any_shown = true
		_add_header(section[1] as String, section[2] as Color)
		for def: QuestDef in entries:
			_add_card(def, account, character, section[2] as Color)
	if not any_shown:
		_list.add_child(UiKit.label("No quests yet. Explore and talk to people with a ! above their heads.", 22, Color(0.75, 0.8, 0.9)))


func _add_header(text: String, color: Color) -> void:
	var label: Label = UiKit.label(text, 26, color)
	label.custom_minimum_size.y = 44.0
	_list.add_child(label)


func _add_card(def: QuestDef, account: AccountData, character: CharacterData, color: Color) -> void:
	var done: bool = QuestRules.is_done(def, account, character)
	var active: bool = QuestRules.is_active(def, account, character)
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.1, 0.11, 0.16) if not done else Color(0.08, 0.1, 0.1), 10, 14.0)
	style.border_color = color if (active or def.quest_type == QuestDef.BLUE) else color.darkened(0.5)
	style.set_border_width_all(2)
	card.add_theme_stylebox_override(&"panel", style)
	_list.add_child(card)
	var info: VBoxContainer = VBoxContainer.new()
	info.add_theme_constant_override(&"separation", 4)
	card.add_child(info)
	var tag: String = ""
	if done:
		tag = "  ✔ Completed"
	elif def.coming_soon:
		tag = "  (awakens in a future update)"
	info.add_child(UiKit.label("%s  ·  Lv. %d%s" % [def.title, def.required_level, tag], 24, color if not done else Color(0.6, 0.75, 0.6)))
	var desc: Label = UiKit.label(def.description, 17, Color(0.7, 0.74, 0.86))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)
	if done:
		return
	if not active and def.quest_type != QuestDef.BLUE:
		var reason: String = QuestRules.can_accept(def, account, character)
		info.add_child(UiKit.label("Available: talk to %s (%s)" % [QuestGiverRules.get_giver_name(def.giver_id), _map_name(def.giver_id)] if reason == "" else "Locked: %s" % reason, 17, Color(1.0, 0.7, 0.45)))
		return
	for i: int in def.objectives.size():
		var objective: QuestObjectiveDef = def.objectives[i]
		var current: int = QuestRules.get_current(def, i, account, character)
		var met: bool = current >= objective.target_count
		info.add_child(UiKit.label("%s %s  (%d/%d)" % ["✔" if met else "•", objective.description, current, objective.target_count],
				18, Color(0.55, 1.0, 0.6) if met else Color(0.9, 0.92, 1.0)))
	info.add_child(UiKit.label(QuestRules.describe_rewards(def), 16, Color(1.0, 0.85, 0.4)))
	if active:
		var pinned: bool = account.active_quest_log.is_pinned(def.id)
		var track: Button = Button.new()
		track.text = "★ Tracked (click to untrack)" if pinned else "☆ Track on screen"
		track.focus_mode = Control.FOCUS_NONE
		track.custom_minimum_size = Vector2(300.0, 44.0)
		track.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		track.pressed.connect(_on_track.bind(def.id))
		info.add_child(track)
	var turn_in: StringName = def.get_turn_in_id()
	if QuestRules.is_turn_in_ready(def, account, character) and turn_in != &"AUTO":
		info.add_child(UiKit.label("✔ Ready! Turn in at %s (%s)" % [QuestGiverRules.get_giver_name(turn_in), _map_name(turn_in)], 18, color))


func _on_track(quest_id: StringName) -> void:
	var log: QuestLog = AccountManager.data.active_quest_log
	if not log.set_pinned(quest_id, not log.is_pinned(quest_id)):
		_status.text = "You can track up to %d quests: untrack one first" % QuestLog.MAX_PINNED
	else:
		_status.text = ""
	AccountManager.quests_changed.emit()


static func _map_name(giver_id: StringName) -> String:
	var map: MapDef = MapCatalog.get_map(QuestGiverRules.get_giver_map(giver_id))
	return map.display_name if map != null else "?"


func _build_layout() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 120.0
	panel.offset_top = 40.0
	panel.offset_right = -120.0
	panel.offset_bottom = -40.0
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.06, 0.07, 0.11, 0.97), 16, 22.0)
	style.border_color = Color(0.35, 0.38, 0.5)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 12)
	panel.add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	root.add_child(header)
	_title = UiKit.label("Quest Log", 32, Color(1.0, 0.9, 0.62))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close_button: Button = UiKit.button("Close\n(L)", 130.0)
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
