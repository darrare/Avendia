class_name QuestTracker
extends PanelContainer
## On-screen quest tracker (under the potion belt). Shows the quests pinned in the Quest
## Log (up to QuestLog.MAX_PINNED); each can be folded to its title, and the whole
## tracker can be minimized. A one-line "what next" hint appears when nothing is pinned
## or a quest is waiting to be handed in.

const REFRESH_SECONDS: float = 0.3
const COLORS: Dictionary[StringName, Color] = {
	QuestDef.ORANGE: Color(1.0, 0.62, 0.2),
	QuestDef.TEAL: Color(0.25, 0.85, 0.8),
	QuestDef.YELLOW: Color(1.0, 0.9, 0.3),
	QuestDef.BLUE: Color(0.45, 0.7, 1.0),
}

var _player: Player
var _rows: VBoxContainer
var _timer: float = 0.0
var _signature: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(560.0, 0.0)
	add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.05, 0.06, 0.1, 0.72), 10, 10.0))
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override(&"separation", 4)
	add_child(_rows)


func bind(player: Player) -> void:
	_player = player
	AccountManager.quests_changed.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = REFRESH_SECONDS
		refresh()


func refresh() -> void:
	var character: CharacterData = _player.character if _player != null else null
	if character == null:
		visible = false
		return
	var account: AccountData = AccountManager.data
	var log: QuestLog = account.active_quest_log
	var entries: Array[QuestDef] = []
	for id: StringName in log.pinned:
		var def: QuestDef = QuestCatalog.get_quest(id)
		if def != null and QuestRules.is_active(def, account, character):
			entries.append(def)
	var hint: Dictionary = QuestGiverRules.get_next_hint(account, character)
	var hint_text: String = str(hint.get("text", ""))
	# Rebuild only when something visible changed (keeps buttons clickable).
	var signature: String = "%s|%s|%s" % [log.tracker_minimized, hint_text, log.collapsed]
	for def: QuestDef in entries:
		signature += "|%s" % def.id
		for i: int in def.objectives.size():
			signature += ":%d" % QuestRules.get_current(def, i, account, character)
	if signature == _signature:
		return
	_signature = signature
	for child: Node in _rows.get_children():
		child.queue_free()
	visible = not entries.is_empty() or hint_text != ""
	if not visible:
		return
	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(header)
	var title: Label = UiKit.label("Quests (%d/%d)" % [entries.size(), QuestLog.MAX_PINNED], 20, Color(0.95, 0.95, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var toggle: Button = _small_button("▸ Show" if log.tracker_minimized else "▾ Hide")
	toggle.pressed.connect(_on_toggle_minimized)
	header.add_child(toggle)
	if log.tracker_minimized:
		return
	for def: QuestDef in entries:
		var color: Color = COLORS.get(def.quest_type, Color.WHITE)
		var folded: bool = log.collapsed.has(def.id)
		var ready: bool = QuestRules.is_turn_in_ready(def, account, character)
		var button: Button = _small_button("%s %s%s" % ["▸" if folded else "▾", def.title, "  ✔ turn in" if ready else ""])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_color_override(&"font_color", color)
		button.add_theme_color_override(&"font_hover_color", color.lightened(0.3))
		button.pressed.connect(_on_toggle_folded.bind(def.id))
		_rows.add_child(button)
		if folded:
			continue
		var body: Label = UiKit.label(_quest_lines(def, account, character), 17, Color(0.88, 0.9, 0.95))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows.add_child(body)
	if hint_text != "" and (entries.is_empty() or not log.tracker_minimized):
		var hint_label: Label = UiKit.label("➜ " + hint_text, 17, Color(1.0, 0.85, 0.4))
		hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows.add_child(hint_label)


static func _small_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", 19)
	button.custom_minimum_size = Vector2(0.0, 36.0)
	return button


func _on_toggle_minimized() -> void:
	AccountManager.data.active_quest_log.tracker_minimized = not AccountManager.data.active_quest_log.tracker_minimized
	_signature = ""
	refresh()


func _on_toggle_folded(quest_id: StringName) -> void:
	AccountManager.data.active_quest_log.toggle_collapsed(quest_id)
	_signature = ""
	refresh()


static func _quest_lines(def: QuestDef, account: AccountData, character: CharacterData) -> String:
	if QuestRules.is_turn_in_ready(def, account, character):
		return "Done! Turn in at %s (%s)" % [QuestGiverRules.get_giver_name(def.get_turn_in_id()), QuestGiverRules.get_giver_map_name(def.get_turn_in_id())]
	var lines: PackedStringArray = PackedStringArray()
	for i: int in def.objectives.size():
		var objective: QuestObjectiveDef = def.objectives[i]
		var current: int = QuestRules.get_current(def, i, account, character)
		lines.append("%s %s (%d/%d)" % ["✔" if current >= objective.target_count else "•", objective.description, current, objective.target_count])
	return "\n".join(lines)
