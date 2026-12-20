class_name CauldronPanel
extends CanvasLayer
## Greenhollow Brewing Cauldrons (town facility): 3 upgradeable bays brew reagents,
## upward transmutations and Auto-Potion Belt potions in real time (also offline).
## Left: recipes (queue x1 / x10 / Max into the chosen bay). Right: bay queues with
## Collect / Cancel, plus tier and bay upgrades. All rules live in CauldronRules.

signal open_changed(is_open: bool)

var _player: Player
var _target_bay: int = 0
var _title: Label
var _tier_label: Label
var _upgrade_button: Button
var _bay_box: VBoxContainer
var _recipe_box: VBoxContainer
var _status: Label
var _bar_refs: Array[ProgressBar] = []
var _refresh_queued: bool = false


func _ready() -> void:
	layer = 30
	visible = false
	_build_layout()
	AccountManager.account_changed.connect(_queue_refresh)
	AccountManager.unlocks_changed.connect(_queue_refresh)


func bind(player: Player) -> void:
	_player = player


func is_open() -> bool:
	return visible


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


## Progress bars move every frame; everything else rebuilds on account changes.
func _process(_delta: float) -> void:
	if not visible:
		return
	var cauldron: CauldronData = AccountManager.data.cauldron
	var brew_time: float = CauldronRules.get_brew_seconds(cauldron.tier)
	for i: int in _bar_refs.size():
		_bar_refs[i].value = cauldron.bays[i].progress / brew_time


func _queue_refresh() -> void:
	if _refresh_queued or not visible:
		return
	_refresh_queued = true
	_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	if not visible:
		return
	var account: AccountData = AccountManager.data
	var cauldron: CauldronData = account.cauldron
	_title.text = "Greenhollow Brewing Cauldrons · Gold %d" % account.gold
	_tier_label.text = "Tier %d: %s · brew %.1fs · double-brew %d%% · queue up to %d" % [cauldron.tier, CauldronRules.get_tier_name(cauldron.tier),
			CauldronRules.get_brew_seconds(cauldron.tier), roundi(CauldronRules.get_double_chance(cauldron.tier) * 100.0), CauldronRules.get_capacity(cauldron.tier)]
	var upgrade_reason: String = CauldronRules.can_upgrade_tier(account)
	if cauldron.tier >= 4:
		_upgrade_button.text = "Fully upgraded"
		_upgrade_button.disabled = true
	else:
		var next: int = cauldron.tier + 1
		_upgrade_button.text = "Upgrade to %s\n%s" % [CauldronRules.get_tier_name(next), _cost_text(CauldronRules.TIER_GOLD[next - 1], CauldronRules.get_tier_upgrade_cost(next), account)]
		_upgrade_button.disabled = upgrade_reason != ""
		_upgrade_button.tooltip_text = upgrade_reason
	_build_bays(account)
	_build_recipes(account)


func _build_bays(account: AccountData) -> void:
	_bar_refs.clear()
	for child: Node in _bay_box.get_children():
		child.queue_free()
	for i: int in CauldronData.BAY_COUNT:
		var card: PanelContainer = PanelContainer.new()
		var style: StyleBoxFlat = UiKit.panel_style(Color(0.1, 0.11, 0.16), 10, 12.0)
		style.border_color = Color(0.55, 0.85, 0.5) if i == _target_bay else Color(0.3, 0.33, 0.45)
		style.set_border_width_all(2)
		card.add_theme_stylebox_override(&"panel", style)
		_bay_box.add_child(card)
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override(&"separation", 6)
		card.add_child(box)
		var bay: CauldronBay = account.cauldron.bays[i]
		var bar: ProgressBar = ProgressBar.new()
		bar.max_value = 1.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0.0, 14.0)
		_bar_refs.append(bar)
		if not CauldronRules.is_bay_open(account, i):
			box.add_child(UiKit.label("Bay %d · locked" % (i + 1), 22, Color(0.6, 0.62, 0.7)))
			if i == 0:
				box.add_child(UiKit.label("Unlocked by the quest \"Bubbling Beginnings\" (Lv. 7).", 17, Color(1.0, 0.65, 0.55)))
			elif i == account.cauldron.extra_bays + 1:
				var cost_index: int = account.cauldron.extra_bays
				var unlock: Button = UiKit.button("Unlock Bay %d\n%s" % [i + 1, _cost_text(CauldronRules.BAY_GOLD[cost_index], CauldronRules.get_bay_cost(cost_index), account)], 300.0)
				var reason: String = CauldronRules.can_unlock_bay(account)
				unlock.disabled = reason != ""
				unlock.tooltip_text = reason
				unlock.pressed.connect(_on_unlock_bay)
				box.add_child(unlock)
			bar.visible = false
			box.add_child(bar)
			continue
		var recipe: BrewRecipeDef = RecipeCatalog.get_recipe(bay.recipe_id)
		var head: HBoxContainer = HBoxContainer.new()
		head.add_theme_constant_override(&"separation", 8)
		box.add_child(head)
		var select: Button = UiKit.button("Bay %d%s" % [i + 1, "  ◀" if i == _target_bay else ""], 140.0)
		select.custom_minimum_size.y = 56.0
		select.pressed.connect(_on_select_bay.bind(i))
		head.add_child(select)
		var summary: String = "Idle"
		if recipe != null and (bay.queued > 0 or bay.ready > 0):
			summary = "%s · queued %d" % [recipe.display_name, bay.queued]
			if bay.ready > 0:
				summary += " · READY x%d" % bay.ready
		var text: Label = UiKit.label(summary, 19, Color(0.9, 0.93, 1.0))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.add_child(text)
		box.add_child(bar)
		var actions: HBoxContainer = HBoxContainer.new()
		actions.add_theme_constant_override(&"separation", 8)
		box.add_child(actions)
		var collect: Button = UiKit.button("Collect", 150.0)
		collect.custom_minimum_size.y = 56.0
		collect.disabled = bay.ready <= 0
		collect.pressed.connect(_on_collect.bind(i))
		actions.add_child(collect)
		var cancel: Button = UiKit.button("Cancel queue", 190.0)
		cancel.custom_minimum_size.y = 56.0
		cancel.disabled = bay.queued <= 0
		cancel.pressed.connect(_on_cancel.bind(i))
		actions.add_child(cancel)


func _build_recipes(account: AccountData) -> void:
	for child: Node in _recipe_box.get_children():
		child.queue_free()
	var groups: Array[StringName] = [BrewRecipeDef.REAGENT, BrewRecipeDef.TRANSMUTE, BrewRecipeDef.POTION]
	var names: Array[String] = ["Crafting & Masterwork Reagents", "Upward Material Transmutation", "Auto-Potion Belt Brews"]
	for g: int in groups.size():
		_recipe_box.add_child(UiKit.label(names[g], 24, Color(1.0, 0.9, 0.62)))
		for recipe: BrewRecipeDef in RecipeCatalog.get_by_category(groups[g]):
			if CauldronRules.is_recipe_visible(account, recipe):
				_add_recipe_row(recipe, account)
	if not CauldronRules.is_tutorial_done(account):
		_recipe_box.add_child(UiKit.label("More recipes, extra bays and tier upgrades unlock once you finish \"Bubbling Beginnings\".", 18, Color(1.0, 0.85, 0.4)))


func _add_recipe_row(recipe: BrewRecipeDef, account: AccountData) -> void:
	var tier_ok: bool = account.cauldron.tier >= recipe.required_tier
	var max_count: int = CauldronRules.get_max_queueable(account, _target_bay, recipe) if CauldronRules.is_bay_open(account, _target_bay) else 0
	var row: PanelContainer = PanelContainer.new()
	row.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.09, 0.1, 0.15), 8, 10.0))
	_recipe_box.add_child(row)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 8)
	row.add_child(line)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(info)
	var craftable: bool = tier_ok and max_count > 0
	var title: String = "%s  →  %s x%d" % [recipe.display_name, ItemCatalog.get_stack_name(recipe.output_id), recipe.output_count]
	if craftable:
		title += "   ★ CRAFTABLE"
		var gold_style: StyleBoxFlat = UiKit.panel_style(Color(0.17, 0.14, 0.06), 8, 10.0)
		gold_style.border_color = Color(1.0, 0.8, 0.2)
		gold_style.set_border_width_all(2)
		row.add_theme_stylebox_override(&"panel", gold_style)
	info.add_child(UiKit.label(title, 20, Color(1.0, 0.86, 0.3) if craftable else (Color(0.92, 0.95, 1.0) if tier_ok else Color(0.55, 0.57, 0.65))))
	var cost_parts: PackedStringArray = PackedStringArray()
	for material_id: StringName in recipe.inputs:
		var have: int = account.get_material_count(material_id)
		cost_parts.append("%s %d/%d" % [ItemCatalog.get_stack_name(material_id), have, recipe.inputs[material_id]])
	var cost_text: String = "  ·  ".join(cost_parts)
	if not tier_ok:
		cost_text = "Needs %s (Tier %d)" % [CauldronRules.get_tier_name(recipe.required_tier), recipe.required_tier]
	var cost_label: Label = UiKit.label(cost_text, 16, Color(0.7, 0.75, 0.88) if tier_ok else Color(1.0, 0.65, 0.55))
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(cost_label)
	for amount: int in [1, 10, -1]:
		var count: int = mini(amount, max_count) if amount > 0 else max_count
		var button: Button = UiKit.button("x1" if amount == 1 else ("x10" if amount == 10 else "Max (%d)" % max_count), 120.0)
		button.custom_minimum_size.y = 56.0
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = not tier_ok or max_count <= 0 or (amount > 0 and max_count < amount)
		button.pressed.connect(_on_queue.bind(recipe.id, count))
		line.add_child(button)


func _cost_text(gold: int, materials: Dictionary[StringName, int], account: AccountData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if gold > 0:
		parts.append("%d Gold" % gold)
	for material_id: StringName in materials:
		parts.append("%d %s (%d)" % [materials[material_id], ItemCatalog.get_stack_name(material_id), account.get_material_count(material_id)])
	return " + ".join(parts)


# --- Actions -----------------------------------------------------------------------------

func _on_select_bay(index: int) -> void:
	_target_bay = index
	_refresh()


func _on_queue(recipe_id: StringName, count: int) -> void:
	var reason: String = CauldronRules.queue(AccountManager.data, _target_bay, RecipeCatalog.get_recipe(recipe_id), count)
	_status.text = "Queued %d in Bay %d" % [count, _target_bay + 1] if reason == "" else reason
	_refresh()


func _on_collect(index: int) -> void:
	var reason: String = CauldronRules.collect(AccountManager.data, index)
	_status.text = "Collected!" if reason == "" else reason
	_refresh()


func _on_cancel(index: int) -> void:
	var reason: String = CauldronRules.cancel(AccountManager.data, index)
	_status.text = "Queue cancelled, inputs refunded to Storage" if reason == "" else reason
	_refresh()


func _on_unlock_bay() -> void:
	var reason: String = CauldronRules.unlock_bay(AccountManager.data)
	_status.text = "Bay unlocked!" if reason == "" else reason
	_refresh()


func _on_upgrade() -> void:
	var reason: String = CauldronRules.upgrade_tier(AccountManager.data)
	_status.text = "Cauldron upgraded!" if reason == "" else reason
	_refresh()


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
	root.add_theme_constant_override(&"separation", 12)
	panel.add_child(root)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	root.add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	_title = UiKit.label("", 30, Color(1.0, 0.9, 0.62))
	titles.add_child(_title)
	_tier_label = UiKit.label("", 19, Color(0.7, 0.85, 0.7))
	titles.add_child(_tier_label)
	_upgrade_button = UiKit.button("", 420.0)
	_upgrade_button.pressed.connect(_on_upgrade)
	header.add_child(_upgrade_button)
	var close_button: Button = UiKit.button("Close\n(Esc)", 130.0)
	close_button.pressed.connect(set_open.bind(false))
	header.add_child(close_button)
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 22)
	root.add_child(body)
	var recipe_scroll: ScrollContainer = ScrollContainer.new()
	recipe_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	recipe_scroll.custom_minimum_size = Vector2(900.0, 0.0)
	body.add_child(recipe_scroll)
	_recipe_box = VBoxContainer.new()
	_recipe_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recipe_box.add_theme_constant_override(&"separation", 8)
	recipe_scroll.add_child(_recipe_box)
	var bay_scroll: ScrollContainer = ScrollContainer.new()
	bay_scroll.custom_minimum_size = Vector2(620.0, 0.0)
	bay_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(bay_scroll)
	_bay_box = VBoxContainer.new()
	_bay_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bay_box.add_theme_constant_override(&"separation", 10)
	bay_scroll.add_child(_bay_box)
	_status = UiKit.label("", 22, Color(0.55, 1.0, 0.6))
	root.add_child(_status)
