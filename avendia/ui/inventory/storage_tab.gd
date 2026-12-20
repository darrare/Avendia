class_name StorageTab
extends VBoxContainer
## Guild Wars 2-style Account Material Storage Bank, grouped by category.

signal cell_pressed(cell_key: String)
signal deposit_requested

## Categories without Zone 1 materials (Zone 2+).
const LOCKED_TEXT: String = "Unlocks with Zone 2 gathering"

var _sections: VBoxContainer
var _total_label: Label


func _init() -> void:
	add_theme_constant_override(&"separation", 12)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	titles.add_child(UiKit.label("Material Storage Bank", 26, Color(1.0, 0.9, 0.62)))
	_total_label = UiKit.label("", 18, Color(0.7, 0.75, 0.88))
	titles.add_child(_total_label)
	var deposit: Button = UiKit.button("Deposit All\nMaterials", 200.0)
	deposit.pressed.connect(deposit_requested.emit)
	header.add_child(deposit)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_sections = VBoxContainer.new()
	_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections.add_theme_constant_override(&"separation", 10)
	scroll.add_child(_sections)


func refresh(account: AccountData, selected_key: String) -> void:
	for child: Node in _sections.get_children():
		child.queue_free()
	var total: int = 0
	for material_id: StringName in account.material_storage.counts:
		total += account.material_storage.counts[material_id]
	_total_label.text = "Unlimited, account-wide stacks · %d materials stored · Crafting pulls from here first" % total
	for category: StringName in MaterialDef.CATEGORIES:
		_sections.add_child(UiKit.label(MaterialDef.get_category_name(category), 22, Color(0.8, 0.9, 1.0)))
		var row: HFlowContainer = HFlowContainer.new()
		row.add_theme_constant_override(&"h_separation", 8)
		row.add_theme_constant_override(&"v_separation", 8)
		_sections.add_child(row)
		var materials: Array[MaterialDef] = []
		for mat_def: MaterialDef in ItemCatalog.get_all_materials():
			if mat_def.category == category:
				materials.append(mat_def)
		if materials.is_empty():
			row.add_child(UiKit.label(LOCKED_TEXT, 18, Color(0.5, 0.53, 0.62)))
			continue
		for mat_def: MaterialDef in materials:
			var cell: ItemCell = ItemCell.new()
			cell.custom_minimum_size = Vector2(150.0, 96.0)
			cell.key = InventorySelection.make_key(InventorySelection.Kind.STORAGE, String(mat_def.id))
			var count: int = account.material_storage.get_count(mat_def.id)
			if count > 0:
				cell.set_stack(mat_def.id, count)
			else:
				cell.set_empty("%s\n0" % mat_def.display_name)
			cell.set_selected(cell.key == selected_key)
			var cell_key: String = cell.key
			cell.pressed.connect(func() -> void: cell_pressed.emit(cell_key))
			row.add_child(cell)
