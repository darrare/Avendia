class_name InventoryPanel
extends CanvasLayer
## Inventory window for the controlled character and the shared account:
## Equipment (paper doll, Auto-Potion Belt, Shared Bag), Material Storage and the
## Crafting Anvil (craft, Masterwork, reroll, salvage). A details pane shows the
## selected cell and its actions. Every action goes through the rule classes and
## then refreshes the character's combat stats.

signal open_changed(is_open: bool)

enum Tab { EQUIPMENT, STORAGE, ANVIL }

const TAB_NAMES: Array[String] = ["Equipment", "Material Storage", "Crafting Anvil"]
const DETAILS_WIDTH: float = 460.0

var current_tab: Tab = Tab.EQUIPMENT
var selection: InventorySelection = InventorySelection.new()

var _player: Player
var _title: Label
var _gold_label: Label
var _tab_buttons: Array[Button] = []
var _tabs: Array[Control] = []
var _equipment_tab: EquipmentTab
var _storage_tab: StorageTab
var _anvil_tab: AnvilTab
var _details_text: RichTextLabel
var _actions: HFlowContainer
var _status: Label
var _confirm_salvage_uuid: String = ""
var _refresh_queued: bool = false
var _belt_refresh_timer: float = 0.0


func _ready() -> void:
	layer = 30
	visible = false
	_build_layout()
	AccountManager.account_changed.connect(_queue_refresh)


func bind(player: Player) -> void:
	_player = player
	player.character_changed.connect(_on_character_changed)
	_on_character_changed()


func is_open() -> bool:
	return visible


func toggle(tab: Tab = Tab.EQUIPMENT) -> void:
	if visible and current_tab == tab:
		set_open(false)
	else:
		open_tab(tab)


func open_tab(tab: Tab) -> void:
	if not AccountManager.has_flag(UnlockFlags.BAG):
		AccountManager.notify_blocked("Your Bag unlocks after \"Welcome to Greenhollow\"")
		return
	if tab == Tab.ANVIL and not AccountManager.has_flag(UnlockFlags.ANVIL):
		AccountManager.notify_blocked("The Anvil is broken: help Blacksmith Hal with \"Mending the Anvil\"")
		return
	current_tab = tab
	set_open(true)
	_refresh()


func set_open(open: bool) -> void:
	if visible == open:
		return
	visible = open
	if open:
		_refresh()
	else:
		_confirm_salvage_uuid = ""
	open_changed.emit(open)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_inventory"):
		if visible or AccountManager.has_flag(UnlockFlags.BAG):
			toggle(current_tab if visible else Tab.EQUIPMENT)
		else:
			AccountManager.notify_blocked("Your Bag unlocks after \"Welcome to Greenhollow\"")
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible or current_tab != Tab.EQUIPMENT:
		return
	# Potion timers tick every frame; refresh the belt text twice a second.
	_belt_refresh_timer -= delta
	if _belt_refresh_timer <= 0.0:
		_belt_refresh_timer = 0.5
		_refresh()


# --- Public actions (buttons, double-clicks and tests) --------------------------

func get_account() -> AccountData:
	return AccountManager.data


func select(cell_key: String) -> void:
	var new_selection: InventorySelection = InventorySelection.from_key(cell_key)
	if new_selection.get_key() != selection.get_key():
		_confirm_salvage_uuid = ""
	selection = new_selection
	_status.text = ""
	_refresh()


func equip_item(uuid: String, slot: StringName = &"") -> String:
	var reason: String = EquipmentRules.equip(get_account(), _player.character, uuid, slot)
	if reason == "":
		var item: ItemInstance = EquipmentRules.find_owned(get_account(), _player.character, uuid)
		for equipped_slot: StringName in _player.character.equipment:
			if _player.character.equipment[equipped_slot] == item:
				selection = InventorySelection.from_key(InventorySelection.make_key(InventorySelection.Kind.EQUIPPED, String(equipped_slot)))
	return _finish(reason, "Equipped")


func unequip_slot(slot: StringName) -> String:
	var item: ItemInstance = _player.character.get_equipped(slot)
	var reason: String = EquipmentRules.unequip(get_account(), _player.character, slot)
	if reason == "" and item != null:
		selection = InventorySelection.from_key(InventorySelection.make_key(InventorySelection.Kind.BAG_ITEM, item.uuid))
	return _finish(reason, "Unequipped")


func salvage_item(uuid: String) -> Dictionary[StringName, int]:
	var refund: Dictionary[StringName, int] = SalvageRules.salvage(get_account(), uuid)
	_confirm_salvage_uuid = ""
	if selection.value == uuid:
		selection.clear()
	_finish("" if not refund.is_empty() else "Only bag items can be salvaged", "Salvaged: " + ItemText.format_materials(refund).replace("[", "").replace("]", ""))
	return refund


func deposit_all() -> int:
	var moved: int = get_account().deposit_all_materials()
	if selection.kind == InventorySelection.Kind.STACK and ItemCatalog.is_material(StringName(selection.value)):
		selection.clear()
	_finish("" if moved > 0 else "No materials in the bag", "Deposited %d material stack%s into Storage" % [moved, "" if moved == 1 else "s"])
	return moved


func craft_recipe(def_id: StringName) -> ItemInstance:
	var def: ItemDef = ItemCatalog.get_item(def_id)
	if def == null:
		_finish("Unknown recipe", "")
		return null
	var reason: String = CraftingRules.can_craft(get_account(), def)
	if reason != "":
		_finish(reason, "")
		return null
	var luck: float = _player.combat.modifiers.get_value(StatIds.LUCK)
	var item: ItemInstance = CraftingRules.craft(get_account(), def, luck, _player.combat.stats.rare_drop_chance)
	AccountManager.report_progress(QuestObjectiveDef.CRAFT, def.slot_type, 1)
	_finish("", "Crafted %s %s (%s percentile)" % [String(item.rarity).capitalize(), def.display_name, ItemText.ordinal(roundi(item.base_percentile * 100.0))])
	return item


func masterwork_item(uuid: String) -> String:
	var item: ItemInstance = EquipmentRules.find_owned(get_account(), _player.character, uuid)
	if item == null:
		return _finish("Item not found", "")
	var reason: String = MasterworkRules.masterwork(get_account(), item)
	var spike: String = " · Milestone spike!" if reason == "" and MasterworkRules.is_milestone(item.masterwork_level) else ""
	if reason == "":
		var item_def: ItemDef = ItemCatalog.get_item(item.def_id)
		if item_def != null:
			AccountManager.report_progress(QuestObjectiveDef.MASTERWORK, item_def.slot_type, item.masterwork_level, true)
	return _finish(reason, "Masterworked to +%d%s" % [item.masterwork_level, spike])


func reroll_milestone(uuid: String, milestone_number: int) -> String:
	var item: ItemInstance = EquipmentRules.find_owned(get_account(), _player.character, uuid)
	if item == null:
		return _finish("Item not found", "")
	return _finish(MasterworkRules.reroll_milestone(get_account(), item, milestone_number), "Milestone +%d spike rerolled" % ((milestone_number + 1) * MasterworkRules.MILESTONE_INTERVAL))


func assign_potion(potion_id: StringName, belt_index: int = -1) -> String:
	var character: CharacterData = _player.character
	var index: int = belt_index
	if index < 0:
		index = 0
		for i: int in character.belt_slots_unlocked:
			if character.potion_belt[i].potion_id == &"" or character.potion_belt[i].potion_id == potion_id:
				index = i
				break
	var reason: String = PotionBeltRules.assign(get_account(), character, potion_id, index)
	if reason == "":
		selection = InventorySelection.from_key(InventorySelection.make_key(InventorySelection.Kind.BELT, str(index)))
	return _finish(reason, "Added to the Auto-Potion Belt")


func remove_potion(belt_index: int) -> String:
	return _finish(PotionBeltRules.remove(get_account(), _player.character, belt_index), "Potions returned to the bag")


func unlock_belt_slot() -> String:
	return _finish(PotionBeltRules.unlock_third_slot(get_account(), _player.character), "3rd belt slot unlocked")


func toggle_debug_augment() -> void:
	var augment: StringName = CraftingRules.get_augment_id(1)
	if get_account().has_augment(augment):
		get_account().lock_augment(augment)
	else:
		get_account().unlock_augment(augment)
	_refresh()


## Activation (double-click / right-click): the natural action for a cell.
func activate(cell_key: String) -> void:
	select(cell_key)
	match selection.kind:
		InventorySelection.Kind.BAG_ITEM:
			equip_item(selection.value)
		InventorySelection.Kind.EQUIPPED:
			unequip_slot(StringName(selection.value))
		InventorySelection.Kind.STACK:
			if ItemCatalog.is_potion(StringName(selection.value)):
				assign_potion(StringName(selection.value))
		InventorySelection.Kind.BELT:
			remove_potion(selection.value.to_int())


## Shared tail of every action: refresh gear stats, the window and the status line.
func _finish(reason: String, success_text: String) -> String:
	if reason == "":
		_player.combat.refresh_equipment()
	_status.text = success_text if reason == "" else reason
	_status.add_theme_color_override(&"font_color", Color(0.55, 1.0, 0.6) if reason == "" else Color(1.0, 0.6, 0.5))
	_refresh()
	return reason


# --- Refresh -----------------------------------------------------------------------

func _on_character_changed() -> void:
	selection.clear()
	_refresh()


func _queue_refresh() -> void:
	if _refresh_queued or not visible:
		return
	_refresh_queued = true
	_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	if _player == null or _player.character == null or not visible:
		return
	var account: AccountData = get_account()
	_title.text = "Inventory · %s (%s)" % [_player.character.display_name, _player.class_def.display_name]
	_gold_label.text = "Gold %d" % account.gold
	for i: int in _tabs.size():
		_tabs[i].visible = i == current_tab
		_tab_buttons[i].disabled = i == current_tab or (i == Tab.ANVIL and not AccountManager.has_flag(UnlockFlags.ANVIL))
	var key: String = selection.get_key()
	match current_tab:
		Tab.EQUIPMENT:
			_equipment_tab.refresh(account, _player, key)
		Tab.STORAGE:
			_storage_tab.refresh(account, key)
		Tab.ANVIL:
			_anvil_tab.refresh(account, _player, key)
	_refresh_details(account)


func _selected_item() -> ItemInstance:
	match selection.kind:
		InventorySelection.Kind.BAG_ITEM:
			return get_account().bag.find_item(selection.value)
		InventorySelection.Kind.EQUIPPED:
			return _player.character.get_equipped(StringName(selection.value))
	return null


func _refresh_details(account: AccountData) -> void:
	for child: Node in _actions.get_children():
		child.queue_free()
	var character: CharacterData = _player.character
	var text: String = "[color=#aab3cc]Select a cell to see details.[/color]"
	match selection.kind:
		InventorySelection.Kind.BAG_ITEM, InventorySelection.Kind.EQUIPPED:
			var item: ItemInstance = _selected_item()
			if item == null:
				selection.clear()
			else:
				text = ItemText.describe_item(item, account) + _comparison_text(item)
				_add_item_actions(account, character, item)
				if current_tab == Tab.ANVIL:
					text += _masterwork_text(account, item)
		InventorySelection.Kind.STACK:
			var stack_id: StringName = StringName(selection.value)
			if account.bag.get_stack_count(stack_id) <= 0:
				selection.clear()
			else:
				text = ItemText.describe_stack(stack_id, account.bag.get_stack_count(stack_id))
				if ItemCatalog.is_potion(stack_id):
					_add_action("Add to Belt", assign_potion.bind(stack_id, -1), "")
				else:
					_add_action("Deposit All\nMaterials", deposit_all, "")
		InventorySelection.Kind.STORAGE:
			var material_id: StringName = StringName(selection.value)
			text = ItemText.describe_stack(material_id, account.storage.get_count(material_id))
		InventorySelection.Kind.BELT:
			var index: int = selection.value.to_int()
			if index >= character.belt_slots_unlocked:
				text = "[font_size=30]Locked Belt Slot[/font_size]\n\nUnlock a 3rd Auto-Potion slot for %d gold." % PotionBeltRules.THIRD_SLOT_GOLD
				_add_action("Unlock\n(%dg)" % PotionBeltRules.THIRD_SLOT_GOLD, unlock_belt_slot, "" if account.gold >= PotionBeltRules.THIRD_SLOT_GOLD else "Not enough gold")
			elif character.potion_belt[index].potion_id == &"":
				text = "[font_size=30]Belt Slot %d[/font_size]\n\nEmpty. Select a potion in the bag and press Add to Belt." % (index + 1)
			else:
				var slot_data: PotionBeltSlot = character.potion_belt[index]
				text = ItemText.describe_stack(slot_data.potion_id, slot_data.count)
				text += "\n\n[color=#8ef08e]Active dose: %ds left[/color]" % ceili(slot_data.remaining) if slot_data.is_active() else ""
				_add_action("Remove\nfrom Belt", remove_potion.bind(index), "")
		InventorySelection.Kind.RECIPE:
			var def: ItemDef = ItemCatalog.get_item(StringName(selection.value))
			if def != null:
				text = _recipe_text(account, def)
				_add_action("Craft", func() -> void: craft_recipe(def.id), CraftingRules.can_craft(account, def))
	_details_text.text = text


func _comparison_text(item: ItemInstance) -> String:
	if selection.kind != InventorySelection.Kind.BAG_ITEM:
		return ""
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def == null:
		return ""
	var target: StringName = EquipmentRules.get_default_slot(_player.character, item)
	var equipped: ItemInstance = _player.character.get_equipped(target)
	if equipped == null:
		return "\n[color=#8ef08e]%s slot is empty[/color]" % EquipmentSlots.get_display_name(target)
	var delta: float = item.get_base_value() - equipped.get_base_value()
	var delta_text: String = ItemText.format_base(def, absf(delta))
	return "\n[color=#%s]%s %s vs. equipped %s[/color]" % ["8ef08e" if delta >= 0.0 else "ff8a7a", "+" if delta >= 0.0 else "−", delta_text, ItemText.get_item_name(equipped)]


func _masterwork_text(account: AccountData, item: ItemInstance) -> String:
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def == null:
		return ""
	var lines: PackedStringArray = PackedStringArray()
	lines.append("")
	if item.masterwork_level >= ItemInstance.MAX_MASTERWORK:
		lines.append("[color=#ffd27a]Fully Masterworked (+20)[/color]")
	else:
		var next_level: int = item.masterwork_level + 1
		var milestone: String = "  [color=#ffd27a](milestone spike)[/color]" if MasterworkRules.is_milestone(next_level) else ""
		lines.append("Next: +%d%s" % [next_level, milestone])
		lines.append("Cost: %s" % ItemText.format_materials(MasterworkRules.get_cost(def, next_level), account))
	for i: int in item.milestone_affix_indices.size():
		var target_index: int = item.milestone_affix_indices[i]
		var target_name: String = "base stat"
		if target_index >= 0 and target_index < item.standard_affixes.size():
			var affix: AffixDef = ItemCatalog.get_affix(item.get_affix_id(target_index))
			target_name = affix.display_name if affix != null else "affix"
		lines.append("[color=#ffd27a]+%d spike → %s[/color]" % [(i + 1) * MasterworkRules.MILESTONE_INTERVAL, target_name])
	return "\n".join(lines)


func _recipe_text(account: AccountData, def: ItemDef) -> String:
	var window: Vector2 = CraftingRules.get_percentile_range(account, def)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[font_size=30]%s[/font_size]" % def.display_name)
	var archetype: String = "Universal"
	if def.required_archetype != &"":
		var class_def: ClassJobDef = ClassCatalog.get_class_def(def.required_archetype)
		archetype = class_def.display_name if class_def != null else String(def.required_archetype)
	lines.append("[color=#aab3cc]%s · %s · Zone %d[/color]" % [EquipmentSlots.get_display_name(def.slot_type), archetype, def.zone_tier])
	lines.append("")
	lines.append("Base: %s – %s" % [ItemText.format_base(def, def.base_min), ItemText.format_base(def, def.base_max)])
	lines.append("Crafted roll: %s–%s percentile" % [ItemText.ordinal(roundi(window.x * 100.0)), ItemText.ordinal(roundi(window.y * 100.0))])
	lines.append("Rarity: Uncommon to Epic (Legendary only drops)")
	lines.append("")
	lines.append("Materials: %s" % ItemText.format_materials(def.craft_cost, account))
	var gold_color: String = "8ef08e" if account.gold >= def.craft_gold else "ff8a7a"
	lines.append("Gold: [color=#%s]%d (%d)[/color]" % [gold_color, def.craft_gold, account.gold])
	return "\n".join(lines)


func _add_item_actions(account: AccountData, character: CharacterData, item: ItemInstance) -> void:
	if selection.kind == InventorySelection.Kind.BAG_ITEM:
		var target: StringName = EquipmentRules.get_default_slot(character, item)
		_add_action("Equip", equip_item.bind(item.uuid, &""), EquipmentRules.can_equip(character, item, target))
		var def: ItemDef = ItemCatalog.get_item(item.def_id)
		if def != null and def.slot_type == EquipmentSlots.RING_ITEM:
			_add_action("Equip\nRing 2", equip_item.bind(item.uuid, EquipmentSlots.RING_2), EquipmentRules.can_equip(character, item, EquipmentSlots.RING_2))
	else:
		_add_action("Unequip", unequip_slot.bind(StringName(selection.value)), "" if account.bag.get_free_slots() > 0 else "Bag is full")
	if current_tab == Tab.ANVIL:
		_add_action("Masterwork\n+%d" % mini(item.masterwork_level + 1, ItemInstance.MAX_MASTERWORK), masterwork_item.bind(item.uuid), MasterworkRules.can_masterwork(account, item))
		for i: int in item.milestone_affix_indices.size():
			_add_action("Reroll\n+%d spike" % ((i + 1) * MasterworkRules.MILESTONE_INTERVAL), reroll_milestone.bind(item.uuid, i), MasterworkRules.can_reroll(account, item, i))
	if selection.kind == InventorySelection.Kind.BAG_ITEM:
		var confirming: bool = _confirm_salvage_uuid == item.uuid
		_add_action("Confirm\nSalvage?" if confirming else "Salvage", _on_salvage_pressed.bind(item.uuid), "")


func _on_salvage_pressed(uuid: String) -> void:
	if _confirm_salvage_uuid == uuid:
		salvage_item(uuid)
	else:
		_confirm_salvage_uuid = uuid
		_refresh()


## Adds an action button; a non-empty `blocked_reason` disables it and shows why.
func _add_action(text: String, callback: Callable, blocked_reason: String) -> void:
	var button: Button = UiKit.button(text, 140.0)
	button.disabled = blocked_reason != ""
	button.tooltip_text = blocked_reason
	button.pressed.connect(func() -> void: callback.call())
	_actions.add_child(button)


# --- Layout ------------------------------------------------------------------------

func _build_layout() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 40.0
	panel.offset_top = 40.0
	panel.offset_right = -40.0
	panel.offset_bottom = -40.0
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.06, 0.07, 0.11, 0.97), 16, 22.0)
	style.border_color = Color(0.35, 0.38, 0.5)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 14)
	panel.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	root.add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	_title = UiKit.label("", 32, Color(1.0, 0.9, 0.62))
	titles.add_child(_title)
	_gold_label = UiKit.label("", 24, Color(1.0, 0.85, 0.3))
	titles.add_child(_gold_label)
	for i: int in TAB_NAMES.size():
		var tab_button: Button = UiKit.button(TAB_NAMES[i], 210.0)
		tab_button.pressed.connect(open_tab.bind(i as Tab))
		header.add_child(tab_button)
		_tab_buttons.append(tab_button)
	var close_button: Button = UiKit.button("Close\n(I)", 130.0)
	close_button.pressed.connect(set_open.bind(false))
	header.add_child(close_button)

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 22)
	root.add_child(body)

	var tab_host: Control = Control.new()
	tab_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(tab_host)
	_equipment_tab = EquipmentTab.new()
	_equipment_tab.cell_pressed.connect(select)
	_equipment_tab.cell_activated.connect(activate)
	_equipment_tab.deposit_requested.connect(func() -> void: deposit_all())
	_storage_tab = StorageTab.new()
	_storage_tab.cell_pressed.connect(select)
	_storage_tab.deposit_requested.connect(func() -> void: deposit_all())
	_anvil_tab = AnvilTab.new()
	_anvil_tab.cell_pressed.connect(select)
	_anvil_tab.augment_toggle_requested.connect(toggle_debug_augment)
	for tab: Control in [_equipment_tab, _storage_tab, _anvil_tab] as Array[Control]:
		tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tab_host.add_child(tab)
		_tabs.append(tab)

	var details: PanelContainer = PanelContainer.new()
	details.custom_minimum_size = Vector2(DETAILS_WIDTH, 0.0)
	details.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.09, 0.1, 0.15), 12, 16.0))
	body.add_child(details)
	var details_box: VBoxContainer = VBoxContainer.new()
	details_box.add_theme_constant_override(&"separation", 12)
	details.add_child(details_box)
	_details_text = RichTextLabel.new()
	_details_text.bbcode_enabled = true
	_details_text.fit_content = false
	_details_text.scroll_active = true
	_details_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_text.add_theme_font_size_override(&"normal_font_size", 20)
	details_box.add_child(_details_text)
	_status = UiKit.label("", 20, Color(0.55, 1.0, 0.6))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_box.add_child(_status)
	_actions = HFlowContainer.new()
	_actions.add_theme_constant_override(&"h_separation", 10)
	_actions.add_theme_constant_override(&"v_separation", 10)
	details_box.add_child(_actions)
