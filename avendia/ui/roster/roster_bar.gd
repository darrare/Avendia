class_name RosterBar
extends CanvasLayer
## Collapsible 1-click Quick-Swap Roster Bar (top right, under the menu icons).
## Expanded: one portrait per roster slot (click = switch instantly, "+" = create).
## Collapsed: a single portrait of the active character; clicking it expands the
## bar. The bar collapses automatically during active combat and re-expands after.
## Keys 1-4 swap directly; F4 cycles.

signal create_requested

var _player: Player
var _row: HBoxContainer
var _portraits: Array[RosterPortrait] = []
var _toggle: Button
## Player preference (persisted in AccountManager settings).
var manual_collapsed: bool = false
## Click on the collapsed portrait mid-combat: show the full bar until combat ends.
var _peek: bool = false
var _shown_collapsed: bool = false


func _ready() -> void:
	layer = 11
	var anchor: Control = Control.new()
	anchor.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.position = Vector2(-24.0, 136.0)
	add_child(anchor)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 8)
	_row.alignment = BoxContainer.ALIGNMENT_END
	_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	anchor.add_child(_row)
	for i: int in RosterData.MAX_SLOTS:
		var portrait: RosterPortrait = RosterPortrait.new()
		portrait.slot_index = i
		portrait.pressed.connect(_on_portrait_pressed.bind(portrait))
		_row.add_child(portrait)
		_portraits.append(portrait)
	_toggle = UiKit.button("", 56.0)
	_toggle.custom_minimum_size = Vector2(56.0, 104.0)
	_toggle.pressed.connect(toggle_collapsed)
	_row.add_child(_toggle)
	AccountManager.roster_changed.connect(refresh)
	AccountManager.active_character_changed.connect(func(_character: CharacterData) -> void: refresh())
	manual_collapsed = AccountManager.get_setting("roster_bar_collapsed", false) == true
	refresh()


func bind(player: Player) -> void:
	_player = player


func _process(_delta: float) -> void:
	var in_combat: bool = _player != null and _player.combat != null and _player.combat.is_in_combat()
	if not in_combat:
		_peek = false
	if is_collapsed() != _shown_collapsed:
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	for i: int in RosterData.MAX_SLOTS:
		if event.is_action_pressed(StringName("roster_slot_%d" % (i + 1))):
			quick_swap(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"roster_next"):
		AccountManager.switch_to_next()
		get_viewport().set_input_as_handled()


## Effective state: manual preference, or auto-collapse during combat.
func is_collapsed() -> bool:
	var in_combat: bool = _player != null and _player.combat != null and _player.combat.is_in_combat()
	return manual_collapsed or (in_combat and not _peek)


func toggle_collapsed() -> void:
	if is_collapsed() and not manual_collapsed:
		_peek = true
	else:
		manual_collapsed = not manual_collapsed
		_peek = false
		AccountManager.set_setting("roster_bar_collapsed", manual_collapsed)
	refresh()


## Switches to roster slot `index` (no-op if empty/active). Returns true on swap.
func quick_swap(index: int) -> bool:
	return AccountManager.switch_to(index)


func refresh() -> void:
	if _row == null:
		return
	var roster: RosterData = AccountManager.roster
	var collapsed: bool = is_collapsed()
	_shown_collapsed = collapsed
	visible = not roster.is_empty()
	for portrait: RosterPortrait in _portraits:
		var i: int = portrait.slot_index
		var character: CharacterData = roster.get_character(i)
		if character != null:
			portrait.show_character(character, i == roster.active_index)
		elif i < roster.slots_unlocked:
			portrait.show_empty()
		else:
			portrait.show_locked()
		portrait.visible = (i == roster.active_index) if collapsed else true
		portrait.disabled = portrait.mode == RosterPortrait.Mode.LOCKED
	_toggle.text = "»" if not collapsed else "«"
	_toggle.tooltip_text = "Collapse roster" if not collapsed else "Expand roster"


func _on_portrait_pressed(portrait: RosterPortrait) -> void:
	if is_collapsed():
		# Collapsed: the single portrait expands the bar.
		toggle_collapsed()
		return
	match portrait.mode:
		RosterPortrait.Mode.CHARACTER:
			quick_swap(portrait.slot_index)
		RosterPortrait.Mode.EMPTY:
			create_requested.emit()
