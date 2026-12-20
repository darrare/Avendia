class_name VendorPanel
extends CanvasLayer
## Herbalist Mira's stall in Greenhollow Village: ready-made potions for gold, so a
## Healing Draught is always one trip away (brewing and monster drops are the other sources).

signal open_changed(is_open: bool)

## [potion id, price]
const STOCK: Array[Array] = [
	[&"pot_heal_t1", 25],
	[&"pot_heal_t2", 90],
]

var _player: Player
var _title: Label
var _list: VBoxContainer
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


func toggle() -> void:
	set_open(not visible)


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


func _refresh() -> void:
	var account: AccountData = AccountManager.data
	_title.text = "Herbalist Mira's Stall · Gold %d" % account.gold
	for child: Node in _list.get_children():
		child.queue_free()
	for entry: Array in STOCK:
		_add_row(entry[0] as StringName, entry[1] as int, account)
	_list.add_child(UiKit.label("Buy potions here, collect them from monsters, or brew buff potions yourself at the Cauldron.\nPotions go into your Shared Bag; put them on the Auto-Potion Belt in the Equipment tab.", 17, Color(0.7, 0.75, 0.88)))


func _add_row(potion_id: StringName, price: int, account: AccountData) -> void:
	var potion: PotionDef = ItemCatalog.get_potion(potion_id)
	if potion == null:
		return
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.1, 0.11, 0.16), 10, 14.0))
	_list.add_child(card)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	card.add_child(row)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiKit.label("%s   (you have %d)" % [potion.display_name, account.bag.get_stack_count(potion_id)], 24, Color(0.92, 0.95, 1.0)))
	info.add_child(UiKit.label("Restores %d HP · %.0fs cooldown · %d gold each" % [potion.heal_amount, potion.heal_cooldown, price], 17, Color(0.6, 0.85, 1.0)))
	for amount: int in [1, 5, 10]:
		var button: Button = UiKit.button("Buy x%d\n%dg" % [amount, price * amount], 130.0)
		button.disabled = account.gold < price * amount
		button.pressed.connect(_on_buy.bind(potion_id, price, amount))
		row.add_child(button)


func _on_buy(potion_id: StringName, price: int, amount: int) -> void:
	var account: AccountData = AccountManager.data
	var total: int = price * amount
	if account.gold < total:
		_status.text = "Not enough gold"
		return
	if not PotionBeltRules.try_stock(potion_id, amount) and not account.bag.add_stack(potion_id, amount):
		_status.text = "Your Shared Bag is full"
		return
	account.spend_gold(total)
	_status.text = "Bought %d %s" % [amount, ItemCatalog.get_stack_name(potion_id)]
	_refresh()


func _build_layout() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 380.0
	panel.offset_top = 120.0
	panel.offset_right = -380.0
	panel.offset_bottom = -120.0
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
	_title = UiKit.label("", 30, Color(1.0, 0.9, 0.62))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close_button: Button = UiKit.button("Close\n(Esc)", 130.0)
	close_button.pressed.connect(set_open.bind(false))
	header.add_child(close_button)
	_list = VBoxContainer.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 10)
	root.add_child(_list)
	_status = UiKit.label("", 22, Color(0.55, 1.0, 0.6))
	root.add_child(_status)
