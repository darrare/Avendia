class_name EquipmentTab
extends HBoxContainer
## Paper doll (4 Left / 4 Right / 2 Bottom), Auto-Potion Belt and the Shared
## Account Bag with the 1-click "Deposit All Materials" button.

signal cell_pressed(cell_key: String)
signal cell_activated(cell_key: String)
signal deposit_requested

const BAG_COLUMNS: int = 7

var _slot_cells: Dictionary[StringName, ItemCell] = {}
var _belt_cells: Array[ItemCell] = []
var _bag_grid: GridContainer
var _bag_cells: Array[ItemCell] = []
var _bag_title: Label
var _summary: Label
var _belt_hint: Label
var _heal_label: Label
var _heal_slider: HSlider
var _character: CharacterData


func _init() -> void:
	add_theme_constant_override(&"separation", 24)
	_build()


func _on_heal_threshold_changed(value: float) -> void:
	_heal_label.text = "Auto-heal below %d%% HP" % roundi(value)
	if _character != null:
		_character.auto_heal_threshold = value / 100.0


func refresh(account: AccountData, player: Player, selected_key: String) -> void:
	var character: CharacterData = player.character
	_character = character
	_heal_slider.set_value_no_signal(character.auto_heal_threshold * 100.0)
	_heal_label.text = "Auto-heal below %d%% HP" % roundi(character.auto_heal_threshold * 100.0)
	for slot: StringName in EquipmentSlots.ALL:
		var cell: ItemCell = _slot_cells[slot]
		var item: ItemInstance = character.get_equipped(slot)
		if item != null:
			cell.set_item(item, EquipmentSlots.get_display_name(slot))
		else:
			cell.set_empty(EquipmentSlots.get_display_name(slot))
		cell.set_selected(cell.key == selected_key)

	for i: int in _belt_cells.size():
		var cell: ItemCell = _belt_cells[i]
		var slot_data: PotionBeltSlot = character.potion_belt[i]
		if i >= character.belt_slots_unlocked:
			cell.set_custom("Locked\n%dg" % PotionBeltRules.THIRD_SLOT_GOLD, Color(0.55, 0.55, 0.62))
		elif slot_data.potion_id == &"":
			cell.set_empty("Belt %d\nempty" % (i + 1))
		else:
			var timer: String = "%d:%02d" % [floori(slot_data.remaining / 60.0), floori(fmod(slot_data.remaining, 60.0))] if slot_data.is_active() else "ready"
			cell.set_custom("%s\nx%d  %s" % [ItemCatalog.get_stack_name(slot_data.potion_id), slot_data.count, timer], Color(0.6, 0.85, 1.0))
		cell.set_selected(cell.key == selected_key)

	var bag: ItemBag = account.bag
	_bag_title.text = "Bag: %s   %d / %d" % [player.character.display_name, bag.get_used_slots(), bag.capacity]
	_ensure_bag_cells(bag.capacity)
	var index: int = 0
	for item: ItemInstance in bag.gear:
		_bag_cells[index].key = InventorySelection.make_key(InventorySelection.Kind.BAG_ITEM, item.uuid)
		_bag_cells[index].set_item(item)
		index += 1
	for stack_id: StringName in _sorted_stacks(bag):
		_bag_cells[index].key = InventorySelection.make_key(InventorySelection.Kind.STACK, String(stack_id))
		_bag_cells[index].set_stack(stack_id, bag.get_stack_count(stack_id))
		index += 1
	for i: int in range(index, _bag_cells.size()):
		_bag_cells[i].key = ""
		_bag_cells[i].set_empty("")
	for cell: ItemCell in _bag_cells:
		cell.set_selected(cell.key != "" and cell.key == selected_key)
	_summary.text = _build_summary(player)


func _sorted_stacks(bag: ItemBag) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(bag.stacks.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var a_potion: bool = ItemCatalog.is_potion(a)
		var b_potion: bool = ItemCatalog.is_potion(b)
		if a_potion != b_potion:
			return a_potion
		return String(a) < String(b))
	return ids


func _build_summary(player: Player) -> String:
	var combat: PlayerCombatState = player.combat
	var stats: DerivedStats = combat.stats
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s" % player.character.display_name)
	lines.append("%s Lv.%d" % [player.class_def.display_name, player.character.level])
	lines.append("")
	lines.append("ATK %d" % roundi(stats.base_attack))
	lines.append("HP %d" % stats.max_hp)
	lines.append("Armor %d%%" % roundi(stats.armor * 100.0))
	lines.append("M.Res %d%%" % roundi(stats.magic_resist * 100.0))
	lines.append("Crit %d%%" % roundi(stats.crit_chance * 100.0))
	lines.append("Haste %d%%" % roundi(stats.haste * 100.0))
	lines.append("Luck %d" % roundi(combat.modifiers.get_value(StatIds.LUCK)))
	lines.append("Pickup Radius %d" % roundi(GroundDrop.BASE_PICKUP_RADIUS + combat.modifiers.get_value(StatIds.PICKUP_RADIUS)))
	if combat.shield > 0.0:
		lines.append("Shield %d" % floori(combat.shield))
	for legendary_id: StringName in combat.equipment.legendary_ids:
		var affix: AffixDef = ItemCatalog.get_affix(legendary_id)
		lines.append("◆ %s" % (affix.display_name if affix != null else String(legendary_id)))
	return "\n".join(lines)


func _ensure_bag_cells(capacity: int) -> void:
	while _bag_cells.size() < capacity:
		var cell: ItemCell = _make_cell("")
		_bag_grid.add_child(cell)
		_bag_cells.append(cell)


func _make_cell(cell_key: String) -> ItemCell:
	var cell: ItemCell = ItemCell.new()
	cell.key = cell_key
	cell.pressed.connect(func() -> void:
		if cell.key != "":
			cell_pressed.emit(cell.key))
	cell.activated.connect(func() -> void:
		if cell.key != "":
			cell_activated.emit(cell.key))
	return cell


func _build() -> void:
	var doll_column: VBoxContainer = VBoxContainer.new()
	doll_column.add_theme_constant_override(&"separation", 10)
	add_child(doll_column)
	doll_column.add_child(UiKit.label("Paper Doll", 26, Color(1.0, 0.9, 0.62)))

	var doll: HBoxContainer = HBoxContainer.new()
	doll.add_theme_constant_override(&"separation", 12)
	doll_column.add_child(doll)
	doll.add_child(_slot_column(EquipmentSlots.LEFT_COLUMN))
	var figure: PanelContainer = PanelContainer.new()
	figure.custom_minimum_size = Vector2(200.0, 0.0)
	var figure_style: StyleBoxFlat = StyleBoxFlat.new()
	figure_style.bg_color = Color(0.09, 0.1, 0.15)
	figure_style.set_corner_radius_all(12)
	figure_style.set_content_margin_all(10.0)
	figure.add_theme_stylebox_override(&"panel", figure_style)
	_summary = UiKit.label("", 18, Color(0.85, 0.88, 0.96))
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	figure.add_child(_summary)
	doll.add_child(figure)
	doll.add_child(_slot_column(EquipmentSlots.RIGHT_COLUMN))

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override(&"separation", 12)
	for slot: StringName in EquipmentSlots.BOTTOM_ROW:
		bottom.add_child(_slot_cell(slot))
	doll_column.add_child(bottom)

	doll_column.add_child(UiKit.label("Auto-Potion Belt", 24, Color(1.0, 0.9, 0.62)))
	var belt: HBoxContainer = HBoxContainer.new()
	belt.add_theme_constant_override(&"separation", 12)
	for i: int in CharacterData.BELT_SLOTS_MAX:
		var cell: ItemCell = _make_cell(InventorySelection.make_key(InventorySelection.Kind.BELT, str(i)))
		cell.custom_minimum_size = Vector2(140.0, 104.0)
		belt.add_child(cell)
		_belt_cells.append(cell)
	doll_column.add_child(belt)
	_belt_hint = UiKit.label("Select a potion in the bag, then Add to Belt.\nA new dose is drunk automatically when one ends.", 16, Color(0.6, 0.65, 0.78))
	doll_column.add_child(_belt_hint)
	var threshold_row: HBoxContainer = HBoxContainer.new()
	threshold_row.add_theme_constant_override(&"separation", 12)
	_heal_label = UiKit.label("Auto-heal below 35% HP", 17, Color(0.6, 0.85, 1.0))
	_heal_label.custom_minimum_size.x = 250.0
	threshold_row.add_child(_heal_label)
	_heal_slider = HSlider.new()
	_heal_slider.min_value = 10.0
	_heal_slider.max_value = 90.0
	_heal_slider.step = 5.0
	_heal_slider.custom_minimum_size = Vector2(240.0, 32.0)
	_heal_slider.value_changed.connect(_on_heal_threshold_changed)
	threshold_row.add_child(_heal_slider)
	doll_column.add_child(threshold_row)

	var bag_column: VBoxContainer = VBoxContainer.new()
	bag_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_column.add_theme_constant_override(&"separation", 10)
	add_child(bag_column)
	var bag_header: HBoxContainer = HBoxContainer.new()
	bag_header.add_theme_constant_override(&"separation", 12)
	bag_column.add_child(bag_header)
	_bag_title = UiKit.label("", 26, Color(1.0, 0.9, 0.62))
	_bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_header.add_child(_bag_title)
	var deposit: Button = UiKit.button("Deposit All\nMaterials", 200.0)
	deposit.pressed.connect(deposit_requested.emit)
	bag_header.add_child(deposit)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag_column.add_child(scroll)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = BAG_COLUMNS
	_bag_grid.add_theme_constant_override(&"h_separation", 8)
	_bag_grid.add_theme_constant_override(&"v_separation", 8)
	scroll.add_child(_bag_grid)
	bag_column.add_child(UiKit.label("Click to inspect · double-click / right-click to equip, unequip or add to belt", 16, Color(0.6, 0.65, 0.78)))


func _slot_column(slots: Array[StringName]) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	for slot: StringName in slots:
		column.add_child(_slot_cell(slot))
	return column


func _slot_cell(slot: StringName) -> ItemCell:
	var cell: ItemCell = _make_cell(InventorySelection.make_key(InventorySelection.Kind.EQUIPPED, String(slot)))
	_slot_cells[slot] = cell
	return cell
