class_name AnvilTab
extends HBoxContainer
## Unified Crafting Anvil: recipe list (craft), and an owned-gear picker for
## Masterworking, milestone rerolls and Salvage (actions live in the details pane).

signal cell_pressed(cell_key: String)
signal augment_toggle_requested

var _recipe_list: VBoxContainer
var _gear_flow: HFlowContainer
var _window_label: Label
var _augment_button: Button


func _init() -> void:
	add_theme_constant_override(&"separation", 24)
	var recipes: VBoxContainer = VBoxContainer.new()
	recipes.custom_minimum_size = Vector2(470.0, 0.0)
	recipes.add_theme_constant_override(&"separation", 10)
	add_child(recipes)
	recipes.add_child(UiKit.label("Craft (Zone 1 recipes)", 26, Color(1.0, 0.9, 0.62)))
	_window_label = UiKit.label("", 18, Color(0.7, 0.75, 0.88))
	_window_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipes.add_child(_window_label)
	_augment_button = UiKit.button("", 470.0)
	_augment_button.custom_minimum_size.y = 72.0
	_augment_button.pressed.connect(augment_toggle_requested.emit)
	recipes.add_child(_augment_button)
	var recipe_scroll: ScrollContainer = ScrollContainer.new()
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	recipes.add_child(recipe_scroll)
	_recipe_list = VBoxContainer.new()
	_recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recipe_list.add_theme_constant_override(&"separation", 6)
	recipe_scroll.add_child(_recipe_list)

	var gear: VBoxContainer = VBoxContainer.new()
	gear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear.add_theme_constant_override(&"separation", 10)
	add_child(gear)
	gear.add_child(UiKit.label("Masterwork & Salvage", 26, Color(1.0, 0.9, 0.62)))
	var rules: Label = UiKit.label("+3%% base per level (+1..+20). Reagents double each level (1, 2, 4, 8) and reset each zone tier. Milestones +5/+10/+15/+20 cost 1 Zone Catalyst + 10 reagents and spike a random affix +20%%. Rerolls move a spike (catalyst + %d gold, never refunded). Salvage returns %d%% of invested base materials." % [MasterworkRules.REROLL_GOLD, roundi(AccountData.BASE_SALVAGE_REFUND_RATE * 100.0)], 17, Color(0.7, 0.75, 0.88))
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
	var augmented: bool = account.has_augment(CraftingRules.get_augment_id(1))
	_window_label.text = "Crafted base rolls: 25th–%dth percentile.%s" % [100 if augmented else 75, "" if augmented else " Defeat Sylvanus (Phase 5B) for the Greenhollow Crafting Augment to unlock the 76th–100th."]
	_augment_button.text = "[Debug] Greenhollow Augment: %s" % ("ON" if augmented else "OFF")

	for child: Node in _recipe_list.get_children():
		child.queue_free()
	var defs: Array[ItemDef] = ItemCatalog.get_all_items()
	defs.sort_custom(func(a: ItemDef, b: ItemDef) -> bool:
		return EquipmentSlots.ALL.find(EquipmentSlots.get_slots_for(a.slot_type)[0]) < EquipmentSlots.ALL.find(EquipmentSlots.get_slots_for(b.slot_type)[0]))
	for def: ItemDef in defs:
		var cell: ItemCell = ItemCell.new()
		cell.custom_minimum_size = Vector2(450.0, 76.0)
		cell.key = InventorySelection.make_key(InventorySelection.Kind.RECIPE, String(def.id))
		var can_make: bool = CraftingRules.can_craft(account, def) == ""
		cell.set_custom("%s · %s" % [def.display_name, EquipmentSlots.get_display_name(def.slot_type)], Color(0.55, 1.0, 0.6) if can_make else Color(0.7, 0.72, 0.8))
		cell.set_selected(cell.key == selected_key)
		var cell_key: String = cell.key
		cell.pressed.connect(func() -> void: cell_pressed.emit(cell_key))
		_recipe_list.add_child(cell)

	for child: Node in _gear_flow.get_children():
		child.queue_free()
	for slot: StringName in EquipmentSlots.ALL:
		var item: ItemInstance = player.character.get_equipped(slot)
		if item != null:
			_add_gear_cell(InventorySelection.make_key(InventorySelection.Kind.EQUIPPED, String(slot)), item, "Worn", selected_key)
	for item: ItemInstance in account.bag.gear:
		_add_gear_cell(InventorySelection.make_key(InventorySelection.Kind.BAG_ITEM, item.uuid), item, "", selected_key)
	if _gear_flow.get_child_count() == 0:
		_gear_flow.add_child(UiKit.label("No gear yet: defeat dummies, craft, or press F8 for a debug loot burst.", 18, Color(0.6, 0.65, 0.78)))


func _add_gear_cell(cell_key: String, item: ItemInstance, caption: String, selected_key: String) -> void:
	var cell: ItemCell = ItemCell.new()
	cell.key = cell_key
	cell.set_item(item, caption)
	cell.set_selected(cell_key == selected_key)
	cell.pressed.connect(func() -> void: cell_pressed.emit(cell_key))
	_gear_flow.add_child(cell)
