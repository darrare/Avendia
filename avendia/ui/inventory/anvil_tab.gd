class_name AnvilTab
extends HBoxContainer
## Anvil tab: an owned-gear picker for Masterworking, milestone rerolls and Salvage (actions live
## in the details pane). Creating gear (recipes, Catalysts, Forge) belongs to the Crafting Bench.

signal cell_pressed(cell_key: String)

var _gear_flow: HFlowContainer


func _init() -> void:
	add_theme_constant_override(&"separation", 24)
	var gear: VBoxContainer = VBoxContainer.new()
	gear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear.add_theme_constant_override(&"separation", 10)
	add_child(gear)
	gear.add_child(UiKit.label("Masterwork & Salvage", 26, Color(1.0, 0.9, 0.62)))
	var rules: Label = UiKit.label("+3%% base per level (+1..+20). Reagents double each level (1, 2, 4, 8) and reset each zone tier. Milestones +5/+10/+15/+20 cost 1 Zone Essence + reagents and spike a random affix. Salvage pays Zone Scrap by zone and rarity (never an investment refund; Legendaries add a Zone Essence). Locked and worn gear is immune to Salvage.", 17, Color(0.7, 0.75, 0.88))
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gear.add_child(rules)
	var gear_scroll: ScrollContainer = ScrollContainer.new()
	gear_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gear_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gear.add_child(gear_scroll)
	_gear_flow = HFlowContainer.new()
	_gear_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_flow.add_theme_constant_override(&"h_separation", 8)
	_gear_flow.add_theme_constant_override(&"v_separation", 8)
	gear_scroll.add_child(_gear_flow)


func refresh(account: AccountData, player: Player, selected_key: String) -> void:
	for child: Node in _gear_flow.get_children():
		child.queue_free()
	for slot: StringName in EquipmentSlots.ALL:
		var item: ItemInstance = player.character.get_equipped(slot)
		if item != null:
			_add_gear_cell(InventorySelection.make_key(InventorySelection.Kind.EQUIPPED, String(slot)), item, "Worn", selected_key)
	for item: ItemInstance in account.bag.gear:
		_add_gear_cell(InventorySelection.make_key(InventorySelection.Kind.BAG_ITEM, item.uuid), item, "[LOCK]" if account.bag.is_item_locked(item) else "", selected_key)
	if _gear_flow.get_child_count() == 0:
		_gear_flow.add_child(UiKit.label("No gear yet: defeat monsters or use the debug panel (F4) for a loot burst.", 18, Color(0.6, 0.65, 0.78)))


func _add_gear_cell(cell_key: String, item: ItemInstance, caption: String, selected_key: String) -> void:
	var cell: ItemCell = ItemCell.new()
	cell.key = cell_key
	cell.set_item(item, caption)
	cell.set_selected(cell_key == selected_key)
	cell.pressed.connect(func() -> void: cell_pressed.emit(cell_key))
	_gear_flow.add_child(cell)
