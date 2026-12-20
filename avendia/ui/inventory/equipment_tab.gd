class_name EquipmentTab
extends HBoxContainer
## Paper doll (4 Left / 4 Right / 2 Bottom) with slot-match highlighting, the HEAL slot and
## Auto-Potion Belt, and the per-character bag with Sort, per-slot Lock, the Loot Filter and the
## 1-click "Deposit All Materials" button.

signal cell_pressed(cell_key: String)
signal cell_activated(cell_key: String)
signal deposit_requested
signal sort_requested
signal loot_filter_changed(max_rarity: int)

const BAG_COLUMNS: int = 7

var _slot_cells: Dictionary[StringName, ItemCell] = {}
var _belt_cells: Array[ItemCell] = []
var _heal_cell: ItemCell
var _filter_button: OptionButton
var _bag_grid: GridContainer
var _bag_cells: Array[ItemCell] = []
var _bag_title: Label
var _summary: Label
var _belt_hint: Label
var _heal_label: Label
var _heal_slider: HSlider
var _character: CharacterData
var _player: Player
var _account: AccountData
var _selected_key: String = ""
var _points_label: Label
var _point_buttons: Dictionary[StringName, Button] = {}


func _init() -> void:
	add_theme_constant_override(&"separation", 24)
	_build()


func _on_heal_threshold_changed(value: float) -> void:
	_heal_label.text = "Auto-heal below %d%% HP" % roundi(value)
	if _character != null:
		_character.auto_heal_threshold = value / 100.0


## Spends one Core Stat Point (+3 per level) on STR / DEX / INT / WIS / VIT.
func _on_point_pressed(stat_id: StringName) -> void:
	if _player == null or _player.combat == null:
		return
	if _player.combat.allocate_core_point(stat_id):
		refresh(_account, _player, _selected_key)


func refresh(account: AccountData, player: Player, selected_key: String) -> void:
	var character: CharacterData = player.character
	_character = character
	_player = player
	_account = account
	_selected_key = selected_key
	_refresh_core_points(character, player.combat)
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

	if character.heal_slot_id == &"" or character.heal_slot_count <= 0:
		_heal_cell.set_empty("HEAL (H)\nempty")
	else:
		var cooldown: float = player.combat.get_heal_cooldown()
		_heal_cell.set_custom("%s\nx%d  %s" % [ItemCatalog.get_stack_name(character.heal_slot_id), character.heal_slot_count, "%.1fs" % cooldown if cooldown > 0.0 else "ready"], Color(1.0, 0.6, 0.6))
	_heal_cell.set_selected(_heal_cell.key == selected_key)

	for i: int in _belt_cells.size():
		var cell: ItemCell = _belt_cells[i]
		var slot_data: PotionBeltSlot = character.potion_belt[i]
		if i >= character.belt_slots_unlocked:
			cell.set_custom("Locked\nquest: Healing\nRemedy", Color(0.55, 0.55, 0.62))
		elif slot_data.potion_id == &"":
			cell.set_empty("Belt %d\nempty" % (i + 1))
		else:
			var timer: String = "%d:%02d" % [floori(slot_data.remaining / 60.0), floori(fmod(slot_data.remaining, 60.0))] if slot_data.is_active() else "ready"
			cell.set_custom("%s\nx%d  %s" % [ItemCatalog.get_stack_name(slot_data.potion_id), slot_data.get_total_count(), timer], Color(0.6, 0.85, 1.0))
		cell.set_selected(cell.key == selected_key)

	var bag: ItemBag = account.bag
	_bag_title.text = "Bag: %s   %d / %d" % [player.character.display_name, bag.get_used_slots(), bag.capacity]
	_filter_button.select(account.loot_filter_max_rarity + 1)
	_ensure_bag_cells(bag.capacity)
	var match_slot: StringName = _get_selected_slot(selected_key, character)
	var match_item: ItemDef = _get_selected_def(selected_key, account)
	var index: int = 0
	for item: ItemInstance in bag.gear:
		var item_cell: ItemCell = _bag_cells[index]
		item_cell.key = InventorySelection.make_key(InventorySelection.Kind.BAG_ITEM, item.uuid)
		item_cell.set_item(item)
		item_cell.set_locked(bag.is_item_locked(item))
		var def: ItemDef = ItemCatalog.get_item(item.def_id)
		item_cell.set_highlighted(match_slot != &"" and def != null and EquipmentSlots.fits(match_slot, def.slot_type))
		index += 1
	# Stacks render in the bag's own order so a cell's position is its lock index.
	for stack_id: StringName in bag.stacks:
		var stack_cell: ItemCell = _bag_cells[index]
		stack_cell.key = InventorySelection.make_key(InventorySelection.Kind.STACK, String(stack_id))
		stack_cell.set_stack(stack_id, bag.get_stack_count(stack_id))
		stack_cell.set_locked(bag.is_stack_locked(stack_id))
		stack_cell.set_highlighted(false)
		index += 1
	for i: int in range(index, _bag_cells.size()):
		_bag_cells[i].key = ""
		_bag_cells[i].set_empty("")
		_bag_cells[i].set_highlighted(false)
	for cell: ItemCell in _bag_cells:
		cell.set_selected(cell.key != "" and cell.key == selected_key)
	# Selecting a bag item lights up the paper-doll slots it fits.
	for slot: StringName in EquipmentSlots.ALL:
		_slot_cells[slot].set_highlighted(match_item != null and EquipmentSlots.fits(slot, match_item.slot_type))
	_summary.text = _build_summary(player)


func _refresh_core_points(character: CharacterData, combat: PlayerCombatState) -> void:
	var unspent: int = character.get_unspent_core_points()
	_points_label.text = "Stat Points: %d  (+%d per level)" % [unspent, CombatCalculator.CORE_POINTS_PER_LEVEL]
	for stat_id: StringName in StatIds.CORE:
		var button: Button = _point_buttons[stat_id]
		button.text = "+%s\n%d" % [stat_id, combat.stats.get_core_value(stat_id)]
		button.disabled = unspent <= 0


## Equipment slot the current selection stands for (a worn item's slot), else &"".
func _get_selected_slot(selected_key: String, character: CharacterData) -> StringName:
	var selection: InventorySelection = InventorySelection.from_key(selected_key)
	if selection.kind == InventorySelection.Kind.EQUIPPED and character.get_equipped(StringName(selection.value)) != null:
		return StringName(selection.value)
	return &""


## Template of the selected bag item, if a bag item is selected.
func _get_selected_def(selected_key: String, account: AccountData) -> ItemDef:
	var selection: InventorySelection = InventorySelection.from_key(selected_key)
	if selection.kind != InventorySelection.Kind.BAG_ITEM:
		return null
	var item: ItemInstance = account.bag.find_item(selection.value)
	return ItemCatalog.get_item(item.def_id) if item != null else null


func _build_summary(player: Player) -> String:
	var combat: PlayerCombatState = player.combat
	var stats: DerivedStats = combat.stats
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s" % player.character.display_name)
	lines.append("%s Lv.%d" % [player.class_def.display_name, player.character.level])
	lines.append("")
	lines.append("ATK %d" % roundi(stats.get_attack(StatIds.MAGICAL if player.class_def.primary_damage_stat == StatIds.INT else StatIds.PHYSICAL)))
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
	# The doll column scrolls vertically as a safety net so nothing can run off the screen.
	var doll_scroll: ScrollContainer = ScrollContainer.new()
	doll_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	doll_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(doll_scroll)
	var doll_column: VBoxContainer = VBoxContainer.new()
	doll_column.add_theme_constant_override(&"separation", 8)
	doll_scroll.add_child(doll_column)
	doll_column.add_child(UiKit.label("Paper Doll", 24, Color(1.0, 0.9, 0.62)))

	var doll: HBoxContainer = HBoxContainer.new()
	doll.add_theme_constant_override(&"separation", 12)
	doll_column.add_child(doll)
	doll.add_child(_slot_column(EquipmentSlots.LEFT_COLUMN))
	var figure: PanelContainer = PanelContainer.new()
	figure.custom_minimum_size = Vector2(196.0, 0.0)
	var figure_style: StyleBoxFlat = StyleBoxFlat.new()
	figure_style.bg_color = Color(0.09, 0.1, 0.15)
	figure_style.set_corner_radius_all(12)
	figure_style.set_content_margin_all(10.0)
	figure.add_theme_stylebox_override(&"panel", figure_style)
	_summary = UiKit.label("", 16, Color(0.85, 0.88, 0.96))
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var figure_box: VBoxContainer = VBoxContainer.new()
	figure_box.add_theme_constant_override(&"separation", 8)
	figure.add_child(figure_box)
	figure_box.add_child(_summary)
	_points_label = UiKit.label("", 16, Color(0.7, 0.9, 1.0))
	_points_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	figure_box.add_child(_points_label)
	var point_grid: GridContainer = GridContainer.new()
	point_grid.columns = 3
	point_grid.add_theme_constant_override(&"h_separation", 4)
	point_grid.add_theme_constant_override(&"v_separation", 4)
	figure_box.add_child(point_grid)
	for stat_id: StringName in StatIds.CORE:
		var point_button: Button = Button.new()
		point_button.custom_minimum_size = Vector2(60.0, 44.0)
		point_button.focus_mode = Control.FOCUS_NONE
		point_button.add_theme_font_size_override(&"font_size", 14)
		point_button.pressed.connect(_on_point_pressed.bind(stat_id))
		point_grid.add_child(point_button)
		_point_buttons[stat_id] = point_button
	doll.add_child(figure)
	doll.add_child(_slot_column(EquipmentSlots.RIGHT_COLUMN))

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override(&"separation", 12)
	for slot: StringName in EquipmentSlots.BOTTOM_ROW:
		bottom.add_child(_slot_cell(slot))
	doll_column.add_child(bottom)

	doll_column.add_child(UiKit.label("Heal Slot & Auto-Potion Belt", 20, Color(1.0, 0.9, 0.62)))
	var belt: HBoxContainer = HBoxContainer.new()
	belt.add_theme_constant_override(&"separation", 12)
	_heal_cell = _make_cell(InventorySelection.make_key(InventorySelection.Kind.BELT, InventorySelection.HEAL_VALUE))
	_heal_cell.custom_minimum_size = Vector2(108.0, 104.0)
	belt.add_child(_heal_cell)
	for i: int in CharacterData.BELT_SLOTS_MAX:
		var cell: ItemCell = _make_cell(InventorySelection.make_key(InventorySelection.Kind.BELT, str(i)))
		cell.custom_minimum_size = Vector2(108.0, 104.0)
		belt.add_child(cell)
		_belt_cells.append(cell)
	doll_column.add_child(belt)
	_belt_hint = UiKit.label("Select a potion in the bag, then Add to Belt (Healing Draughts fill the HEAL slot). Rank I + II of one potion share a slot.", 15, Color(0.6, 0.65, 0.78))
	_belt_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	doll_column.add_child(_belt_hint)
	var threshold_row: HBoxContainer = HBoxContainer.new()
	threshold_row.add_theme_constant_override(&"separation", 12)
	_heal_label = UiKit.label("Auto-heal below 35% HP", 17, Color(0.6, 0.85, 1.0))
	_heal_label.custom_minimum_size.x = 210.0
	threshold_row.add_child(_heal_label)
	_heal_slider = HSlider.new()
	_heal_slider.min_value = 10.0
	_heal_slider.max_value = 90.0
	_heal_slider.step = 5.0
	_heal_slider.custom_minimum_size = Vector2(200.0, 32.0)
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
	_filter_button = OptionButton.new()
	_filter_button.custom_minimum_size = Vector2(190.0, 72.0)
	_filter_button.focus_mode = Control.FOCUS_NONE
	_filter_button.add_theme_font_size_override(&"font_size", 17)
	_filter_button.tooltip_text = "Loot Filter: ground drops up to this rarity are auto-salvaged (Anvil Lv. 5+) or destroyed"
	for label_text: String in ["Filter: Off", "Filter: Common", "Filter: Uncommon", "Filter: Rare"]:
		_filter_button.add_item(label_text)
	_filter_button.item_selected.connect(func(selected: int) -> void: loot_filter_changed.emit(selected - 1))
	bag_header.add_child(_filter_button)
	var sort: Button = UiKit.button("Sort", 110.0)
	sort.pressed.connect(sort_requested.emit)
	bag_header.add_child(sort)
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
	var bag_hint: Label = UiKit.label("Click to inspect · double-click / right-click to equip, unequip or add to belt · Lock in the details pane", 16, Color(0.6, 0.65, 0.78))
	bag_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bag_column.add_child(bag_hint)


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
