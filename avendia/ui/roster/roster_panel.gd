class_name RosterPanel
extends CanvasLayer
## Roster management: create characters (playable vertical-slice classes plus
## locked cards for upcoming launch archetypes), switch to or delete existing ones.
## At boot (and after a save wipe) it opens in login mode: an opaque character
## select / create screen that cannot be closed until a hero has been chosen.

signal open_changed(is_open: bool)
## Login mode only: the player picked (or just created) the hero to play.
signal character_chosen

const RANDOM_NAMES: Array[String] = ["Aldric", "Lyra", "Brann", "Seren", "Talia", "Corwin", "Mira", "Edda", "Rowan", "Isolde", "Fenn", "Kael"]

var selected_class: StringName = ClassCatalog.WARRIOR
## Login screen: opaque backdrop, no Close button, the game stays parked until a hero is chosen.
var login_mode: bool = false
## Login screen on a fresh account (nothing to select yet).
var first_run: bool = false

var _backdrop: ColorRect
var _title: Label
var _slots_label: Label
var _close_button: Button
var _list: VBoxContainer
var _class_buttons: Dictionary[StringName, Button] = {}
var _name_edit: LineEdit
var _create_button: Button
var _status: Label
var _wipe_button: Button
var _confirm_delete_index: int = -1
var _confirm_wipe: bool = false


func _ready() -> void:
	layer = 32
	visible = false
	_build_layout()
	AccountManager.roster_changed.connect(_refresh)
	AccountManager.active_character_changed.connect(func(_character: CharacterData) -> void: _refresh())


func is_open() -> bool:
	return visible


func toggle() -> void:
	set_open(not visible)


## `as_first_run`: fresh account, the login screen stays until a character is created.
func open(as_first_run: bool = false) -> void:
	first_run = as_first_run
	login_mode = as_first_run
	set_open(true)
	_refresh()
	if _name_edit.text.strip_edges() == "":
		_name_edit.text = suggest_name()


## Boot with an existing save: the login screen lists the saved heroes.
func open_login() -> void:
	login_mode = true
	first_run = AccountManager.roster.is_empty()
	set_open(true)
	_refresh()
	if _name_edit.text.strip_edges() == "":
		_name_edit.text = suggest_name()


## A character became active while the login screen was up: leave login mode.
func end_first_run() -> void:
	if not login_mode:
		return
	login_mode = false
	first_run = false
	set_open(false)


func set_open(open_panel: bool) -> void:
	if not open_panel and login_mode:
		return
	if visible == open_panel:
		_refresh()
		return
	visible = open_panel
	_confirm_delete_index = -1
	_confirm_wipe = false
	if open_panel:
		_status.text = ""
		_refresh()
	open_changed.emit(open_panel)


func _unhandled_input(event: InputEvent) -> void:
	if visible and not login_mode and event.is_action_pressed(&"ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


# --- Actions ---------------------------------------------------------------------

func select_class(class_id: StringName) -> void:
	if ClassCatalog.is_playable(class_id):
		selected_class = class_id
	_refresh()


func suggest_name() -> String:
	var candidates: Array[String] = []
	for candidate: String in RANDOM_NAMES:
		if AccountManager.roster.validate_name(candidate) == "":
			candidates.append(candidate)
	return candidates[randi() % candidates.size()] if not candidates.is_empty() else ""


## Creates a character of `class_id` (defaults to the selected class and typed name).
func create(class_id: StringName = &"", raw_name: String = "") -> CharacterData:
	var chosen_class: StringName = class_id if class_id != &"" else selected_class
	var chosen_name: String = raw_name if raw_name != "" else _name_edit.text
	var reason: String = AccountManager.roster.can_create()
	if reason == "":
		reason = AccountManager.roster.validate_name(chosen_name)
	if reason != "":
		_set_status(reason, false)
		return null
	var character: CharacterData = AccountManager.create_character(chosen_class, chosen_name)
	if character == null:
		_set_status("Could not create that character", false)
		return null
	_name_edit.text = suggest_name()
	_set_status("Created %s the %s" % [character.display_name, ClassCatalog.get_class_def(character.class_id).display_name], true)
	if login_mode:
		# A hero created from the login screen is the one that gets played.
		var index: int = AccountManager.roster.characters.find(character)
		if index != AccountManager.roster.active_character_index:
			AccountManager.switch_to(index)
		if login_mode:
			_finish_login()
	return character


func play(index: int) -> void:
	# switch_to() refuses the already-active slot, which is exactly the one a login picks.
	if AccountManager.switch_to(index) or (login_mode and index == AccountManager.roster.active_character_index):
		if login_mode:
			_finish_login()
		else:
			set_open(false)


func _finish_login() -> void:
	login_mode = false
	first_run = false
	set_open(false)
	character_chosen.emit()


## Two-step from the UI (confirm); direct when called with confirmed = true.
func delete(index: int, confirmed: bool = true) -> String:
	if not confirmed and _confirm_delete_index != index:
		_confirm_delete_index = index
		_refresh()
		return "confirm"
	_confirm_delete_index = -1
	var character: CharacterData = AccountManager.roster.get_character(index)
	var display: String = character.display_name if character != null else ""
	var reason: String = AccountManager.delete_character(index)
	_set_status(reason if reason != "" else "%s left the roster; their gear is in the Shared Bag" % display, reason == "")
	_refresh()
	return reason


func _on_wipe_pressed() -> void:
	if not _confirm_wipe:
		_confirm_wipe = true
		_refresh()
		return
	_confirm_wipe = false
	SaveManager.delete_save()
	open(true)


# --- Refresh -----------------------------------------------------------------------

func _set_status(text: String, success: bool) -> void:
	_status.text = text
	_status.add_theme_color_override(&"font_color", Color(0.55, 1.0, 0.6) if success else Color(1.0, 0.6, 0.5))


func _refresh() -> void:
	if not visible or _list == null:
		return
	var roster: RosterData = AccountManager.roster
	_backdrop.color = Color(0.03, 0.04, 0.08, 1.0) if login_mode else Color(0.0, 0.0, 0.03, 0.7)
	if login_mode:
		_title.text = "Avendia: Trial of Heroes"
	else:
		_title.text = "Roster"
	_slots_label.text = "%d / %d roster slots used · gear, gold and materials are shared by every character" % [roster.size(), roster.unlocked_slots]
	_close_button.visible = not login_mode and not roster.is_empty()
	for child: Node in _list.get_children():
		child.queue_free()
	if roster.is_empty():
		_list.add_child(UiKit.label("No heroes yet. Pick a class and a name to begin your trial.", 20, Color(0.7, 0.75, 0.88)))
	for i: int in roster.size():
		_list.add_child(_character_row(i, roster.get_character(i), i == roster.active_character_index))
	for class_id: StringName in _class_buttons:
		var button: Button = _class_buttons[class_id]
		button.disabled = not ClassCatalog.is_playable(class_id)
		var selected: bool = class_id == selected_class
		button.add_theme_color_override(&"font_color", Color(1.0, 0.92, 0.55) if selected else Color(0.9, 0.92, 0.97))
		button.add_theme_stylebox_override(&"normal", _card_style(class_id, selected))
	var blocked: String = roster.can_create()
	_create_button.disabled = blocked != ""
	_create_button.tooltip_text = blocked
	if blocked != "" and _status.text == "":
		_set_status(blocked, false)
	_wipe_button.text = "[Debug] Confirm wipe?" if _confirm_wipe else "[Debug] Wipe save\n& new game"


func _character_row(index: int, character: CharacterData, active: bool) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var portrait: RosterPortrait = RosterPortrait.new()
	portrait.show_character(character, active)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	var class_def: ClassJobDef = ClassCatalog.get_class_def(character.class_id)
	var info: Label = UiKit.label("%s%s\n%s · Lv.%d\n%d gear equipped" % [character.display_name, "  (playing)" if active else "", class_def.display_name if class_def != null else "?", character.level, character.equipment.size()], 20, Color(0.9, 0.92, 0.97))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var play_button: Button = UiKit.button("Play", 110.0)
	play_button.disabled = active and not login_mode
	play_button.pressed.connect(play.bind(index))
	row.add_child(play_button)
	var delete_button: Button = UiKit.button("Confirm?" if _confirm_delete_index == index else "Delete", 120.0)
	delete_button.disabled = AccountManager.roster.size() <= 1
	delete_button.tooltip_text = "Equipped gear and belt potions return to the Shared Bag"
	delete_button.pressed.connect(func() -> void: delete(index, false))
	row.add_child(delete_button)
	return row


func _card_style(class_id: StringName, selected: bool) -> StyleBoxFlat:
	var color: Color = Color(0.4, 0.42, 0.5)
	var class_def: ClassJobDef = ClassCatalog.get_class_def(class_id) if ClassCatalog.is_playable(class_id) else null
	if class_def != null:
		color = class_def.hud_color
	var style: StyleBoxFlat = UiKit.panel_style(color.darkened(0.75 if selected else 0.85), 12, 10.0)
	style.border_color = Color(1.0, 0.92, 0.55) if selected else color.darkened(0.3)
	style.set_border_width_all(4 if selected else 2)
	return style


# --- Layout ------------------------------------------------------------------------

func _build_layout() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 140.0
	panel.offset_top = 80.0
	panel.offset_right = -140.0
	panel.offset_bottom = -80.0
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.06, 0.07, 0.11, 0.97), 16, 24.0)
	style.border_color = Color(0.35, 0.38, 0.5)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 16)
	panel.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	root.add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	_title = UiKit.label("", 34, Color(1.0, 0.9, 0.62))
	titles.add_child(_title)
	_slots_label = UiKit.label("", 20, Color(0.7, 0.75, 0.88))
	titles.add_child(_slots_label)
	_close_button = UiKit.button("Close", 130.0)
	_close_button.pressed.connect(set_open.bind(false))
	header.add_child(_close_button)

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 30)
	root.add_child(body)

	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 12)
	body.add_child(left)
	left.add_child(UiKit.label("Your Characters", 26, Color(1.0, 0.9, 0.62)))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 10)
	scroll.add_child(_list)

	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size = Vector2(720.0, 0.0)
	right.add_theme_constant_override(&"separation", 14)
	body.add_child(right)
	right.add_child(UiKit.label("Create a Character", 26, Color(1.0, 0.9, 0.62)))
	var cards: GridContainer = GridContainer.new()
	cards.columns = 2
	cards.add_theme_constant_override(&"h_separation", 12)
	cards.add_theme_constant_override(&"v_separation", 12)
	right.add_child(cards)
	for class_id: StringName in ClassCatalog.get_vertical_slice_ids():
		var class_def: ClassJobDef = ClassCatalog.get_class_def(class_id)
		var text: String = "%s\nPrimary %s · %s" % [class_def.display_name, class_def.primary_damage_stat, String(class_def.resource_type).capitalize()]
		cards.add_child(_class_card(class_id, text))
	for upcoming: Dictionary in ClassCatalog.UPCOMING_CLASSES:
		var upcoming_id: StringName = StringName(SerializationUtil.get_string(upcoming, "id", ""))
		var text: String = "%s (coming at launch)\n%s" % [SerializationUtil.get_string(upcoming, "name", "?"), SerializationUtil.get_string(upcoming, "blurb", "")]
		cards.add_child(_class_card(upcoming_id, text))

	right.add_child(UiKit.label("Name", 22, Color(0.8, 0.9, 1.0)))
	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override(&"separation", 10)
	right.add_child(name_row)
	_name_edit = LineEdit.new()
	_name_edit.max_length = RosterData.NAME_MAX
	_name_edit.placeholder_text = "Hero name"
	_name_edit.custom_minimum_size = Vector2(0.0, 96.0)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_size_override(&"font_size", 28)
	_name_edit.text_submitted.connect(func(_text: String) -> void: create())
	name_row.add_child(_name_edit)
	var random_button: Button = UiKit.button("Random", 140.0)
	random_button.pressed.connect(func() -> void: _name_edit.text = suggest_name())
	name_row.add_child(random_button)
	_create_button = UiKit.button("Create Character", 720.0)
	_create_button.pressed.connect(func() -> void: create())
	right.add_child(_create_button)
	_status = UiKit.label("", 20, Color(0.55, 1.0, 0.6))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_status)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(footer)
	_wipe_button = UiKit.button("", 230.0)
	_wipe_button.pressed.connect(_on_wipe_pressed)
	footer.add_child(_wipe_button)


func _class_card(class_id: StringName, text: String) -> Button:
	var card: Button = UiKit.button(text, 354.0)
	card.custom_minimum_size = Vector2(354.0, 110.0)
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.pressed.connect(select_class.bind(class_id))
	_class_buttons[class_id] = card
	return card
