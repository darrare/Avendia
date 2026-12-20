class_name BankPanel
extends CanvasLayer
## Account Bank (Banker Odell, Greenhollow Village). Left: the active character's bag.
## Right: the shared 96-slot bank (unlimited stack size). Both sides mirror each other: Sort
## button, per-slot Lock (right-click / double-click toggles; Sort skips locked slots) and gold
## (character wallet vs `bank_gold`). Click an item or stack to move it across; materials
## stay in the account-bound Material Storage.

signal open_changed(is_open: bool)
signal materials_requested

var _player: Player
var _title: Label
var _bag_box: HFlowContainer
var _bank_box: HFlowContainer
var _bag_label: Label
var _bank_label: Label
var _gold_label: Label
var _status: Label


func _ready() -> void:
	layer = 30
	visible = false
	_build_layout()
	AccountManager.account_changed.connect(_refresh_if_open)


func bind(player: Player) -> void:
	_player = player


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


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _character() -> CharacterData:
	return AccountManager.get_active_character()


func _refresh() -> void:
	var character: CharacterData = _character()
	if character == null:
		return
	var account: AccountData = AccountManager.data
	_title.text = "Account Bank · %s" % character.display_name
	_bag_label.text = "Bag: %s   %d / %d" % [character.display_name, character.bag.get_used_slots(), character.bag.capacity]
	_bank_label.text = "Account Bank   %d / %d" % [account.bank.get_used_slots(), account.bank.capacity]
	_gold_label.text = "%s: %d gold      Bank: %d gold" % [character.display_name, character.gold, account.bank_gold]
	_fill(_bag_box, character.bag, true)
	_fill(_bank_box, account.bank, false)


func _fill(box: Container, bag: ItemBag, from_bag: bool) -> void:
	for child: Node in box.get_children():
		child.queue_free()
	for item: ItemInstance in bag.gear:
		var cell: ItemCell = _new_cell()
		cell.set_item(item)
		cell.set_locked(bag.is_item_locked(item))
		cell.pressed.connect(_on_item_pressed.bind(item.uuid, from_bag))
		cell.activated.connect(_toggle_item_lock.bind(bag, item))
		box.add_child(cell)
	# Stacks render in the container's own order so a cell's position is its lock index.
	for stack_id: StringName in bag.stacks:
		var cell: ItemCell = _new_cell()
		cell.set_stack(stack_id, bag.get_stack_count(stack_id))
		cell.set_locked(bag.is_stack_locked(stack_id))
		cell.pressed.connect(_on_stack_pressed.bind(stack_id, from_bag))
		cell.activated.connect(_toggle_stack_lock.bind(bag, stack_id))
		box.add_child(cell)


func _toggle_item_lock(bag: ItemBag, item: ItemInstance) -> void:
	_status.text = "Slot locked" if bag.toggle_item_lock(item) else "Slot unlocked"
	_refresh()


func _toggle_stack_lock(bag: ItemBag, stack_id: StringName) -> void:
	_status.text = "Slot locked" if bag.toggle_stack_lock(stack_id) else "Slot unlocked"
	_refresh()


func _on_sort(bag: ItemBag) -> void:
	bag.sort_unlocked()
	_status.text = "Sorted (locked slots untouched)"
	_refresh()


func _new_cell() -> ItemCell:
	var cell: ItemCell = ItemCell.new()
	cell.custom_minimum_size = Vector2(150.0, 96.0)
	return cell


func _on_item_pressed(uuid: String, from_bag: bool) -> void:
	var account: AccountData = AccountManager.data
	var character: CharacterData = _character()
	var reason: String = BankRules.deposit_item(account, character, uuid) if from_bag else BankRules.withdraw_item(account, character, uuid)
	_status.text = reason
	_refresh()


func _on_stack_pressed(stack_id: StringName, from_bag: bool) -> void:
	var account: AccountData = AccountManager.data
	var character: CharacterData = _character()
	var reason: String = BankRules.deposit_stack(account, character, stack_id) if from_bag else BankRules.withdraw_stack(account, character, stack_id)
	_status.text = reason
	_refresh()


func _on_gold(deposit: bool, amount: int) -> void:
	var account: AccountData = AccountManager.data
	var character: CharacterData = _character()
	_status.text = BankRules.deposit_gold(account, character, amount) if deposit else BankRules.withdraw_gold(account, character, amount)
	_refresh()


func _build_layout() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 140.0
	panel.offset_top = 60.0
	panel.offset_right = -140.0
	panel.offset_bottom = -60.0
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.06, 0.07, 0.11, 0.97), 16, 22.0)
	style.border_color = Color(0.35, 0.38, 0.5)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 10)
	panel.add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	root.add_child(header)
	_title = UiKit.label("", 30, Color(1.0, 0.9, 0.62))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var materials: Button = UiKit.button("Materials\n(Storage)", 170.0)
	materials.pressed.connect(func() -> void:
		set_open(false)
		materials_requested.emit())
	header.add_child(materials)
	var close_button: Button = UiKit.button("Close\n(Esc)", 130.0)
	close_button.pressed.connect(set_open.bind(false))
	header.add_child(close_button)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override(&"separation", 16)
	root.add_child(columns)
	_bag_label = UiKit.label("", 22, Color(0.85, 0.9, 1.0))
	_bank_label = UiKit.label("", 22, Color(1.0, 0.9, 0.6))
	_bag_box = _add_column(columns, _bag_label, false)
	_bank_box = _add_column(columns, _bank_label, true)
	_gold_label = UiKit.label("", 22, Color(1.0, 0.85, 0.25))
	root.add_child(_gold_label)
	var gold_row: HBoxContainer = HBoxContainer.new()
	gold_row.add_theme_constant_override(&"separation", 8)
	root.add_child(gold_row)
	for amount: int in [100, 1000, -1]:
		var text: String = "All" if amount < 0 else str(amount)
		var deposit: Button = UiKit.button("Deposit\n%s" % text, 140.0)
		deposit.pressed.connect(_on_gold.bind(true, amount))
		gold_row.add_child(deposit)
	for amount: int in [100, 1000, -1]:
		var text: String = "All" if amount < 0 else str(amount)
		var withdraw: Button = UiKit.button("Withdraw\n%s" % text, 140.0)
		withdraw.pressed.connect(_on_gold.bind(false, amount))
		gold_row.add_child(withdraw)
	_status = UiKit.label("Click an item to move it between your bag and the bank · right-click / double-click locks a slot.", 20, Color(0.55, 1.0, 0.6))
	root.add_child(_status)


func _add_column(parent: Container, header_label: Label, is_bank: bool) -> HFlowContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override(&"separation", 10)
	header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(header_label)
	var sort: Button = UiKit.button("Sort", 100.0)
	sort.pressed.connect(func() -> void:
		var character: CharacterData = _character()
		if is_bank:
			_on_sort(AccountManager.data.bank)
		elif character != null:
			_on_sort(character.bag))
	header_row.add_child(sort)
	column.add_child(header_row)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var flow: HFlowContainer = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(flow)
	return flow
