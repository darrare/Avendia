class_name WorldMapPanel
extends CanvasLayer
## World Map Quick-Teleport (M / MAP icon). One card per Zone 1 map with the active
## character's clear progress. A map opens for a character once it has defeated enough
## monsters on the previous map, so every character must work its way up.

signal open_changed(is_open: bool)

var _player: Player
var _graph: Control
var _info: VBoxContainer
var _maps: Array[MapDef] = []
var _selected_id: StringName = &""
var _status: Label
var _title: Label


func _ready() -> void:
	layer = 30
	visible = false
	_build_layout()
	AccountManager.account_changed.connect(_refresh_if_open)


func bind(player: Player) -> void:
	_player = player


func is_open() -> bool:
	return visible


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
	var character: CharacterData = _player.character if _player != null else null
	if character == null:
		return
	_title.text = "World Map · Zone 1: Greenhollow Meadows · %s" % character.display_name
	if _selected_id == &"" or MapCatalog.get_map(_selected_id) == null:
		_selected_id = character.map_id
	for child: Node in _graph.get_children():
		child.queue_free()
	_maps = MapCatalog.get_all_maps()
	_graph.queue_redraw()
	var zone_0_done: bool = AccountManager.has_flag(UnlockFlags.ZONE_0_COMPLETE)
	for map: MapDef in _maps:
		if map.is_debug and not OS.is_debug_build():
			continue
		if map.zone_id == MapDef.ZONE_0 and zone_0_done:
			continue  # Zone 0 is removed from the World Map once complete
		_add_node(map, character)
	_build_info(character)


func _node_center(map: MapDef) -> Vector2:
	var size: Vector2 = _graph.size if _graph.size.x > 10.0 else Vector2(1000.0, 700.0)
	var pos: Vector2 = map.world_map_position
	return Vector2(lerpf(90.0, size.x - 90.0, pos.x), lerpf(90.0, size.y - 90.0, pos.y))


## Only moves the existing node buttons (never rebuilds), so a resize cannot re-trigger itself.
func _reposition_nodes() -> void:
	for child: Node in _graph.get_children():
		var button: Button = child as Button
		if button != null and button.has_meta(&"map_id"):
			var map: MapDef = MapCatalog.get_map(button.get_meta(&"map_id") as StringName)
			if map != null:
				button.position = _node_center(map) - button.size * 0.5
	_graph.queue_redraw()


func _draw_graph() -> void:
	# Paths between connected maps, under the node buttons.
	for map: MapDef in _maps:
		if map.is_debug:
			continue
		for other_id: StringName in map.connected_map_ids:
			var other: MapDef = MapCatalog.get_map(other_id)
			if other == null or other.is_debug or String(map.id) > String(other_id):
				continue
			if map.zone_id == MapDef.ZONE_0 and AccountManager.has_flag(UnlockFlags.ZONE_0_COMPLETE):
				continue
			_graph.draw_line(_node_center(map), _node_center(other), Color(0.75, 0.62, 0.38, 0.9), 8.0, true)
			_graph.draw_line(_node_center(map), _node_center(other), Color(0.25, 0.2, 0.12, 0.9), 2.0, true)


func _add_node(map: MapDef, character: CharacterData) -> void:
	var reason: String = "" if map.is_debug else QuestRules.get_map_lock_reason(character, map)
	var here: bool = character.map_id == map.id
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(150.0, 110.0)
	button.size = button.custom_minimum_size
	button.position = _node_center(map) - button.size * 0.5
	button.text = "%s\n%s" % [map.display_name, ("Lv " + map.level_range.trim_prefix("Lv. ")) if not map.is_town and not map.is_debug else map.level_range]
	button.add_theme_font_size_override(&"font_size", 17)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var style: StyleBoxFlat = UiKit.panel_style(Color(0.18, 0.22, 0.14) if reason == "" else Color(0.1, 0.1, 0.12), 55, 8.0)
	style.border_color = Color(0.55, 0.95, 0.5) if here else (Color(1.0, 0.9, 0.4) if map.id == _selected_id else Color(0.45, 0.5, 0.35))
	style.set_border_width_all(5 if (here or map.id == _selected_id) else 2)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		button.add_theme_stylebox_override(state, style)
	if reason != "":
		button.text = "🔒 " + button.text
		button.add_theme_color_override(&"font_color", Color(0.6, 0.62, 0.7))
	button.tooltip_text = reason if reason != "" else map.display_name
	button.set_meta(&"map_id", map.id)
	button.pressed.connect(_on_select.bind(map.id))
	_graph.add_child(button)


func _on_select(map_id: StringName) -> void:
	_selected_id = map_id
	_status.text = ""
	_refresh()


func _build_info(character: CharacterData) -> void:
	for child: Node in _info.get_children():
		child.queue_free()
	var map: MapDef = MapCatalog.get_map(_selected_id)
	if map == null:
		return
	var reason: String = "" if map.is_debug else QuestRules.get_map_lock_reason(character, map)
	var here: bool = character.map_id == map.id
	_info.add_child(UiKit.label(map.display_name, 28, Color(1.0, 0.92, 0.65)))
	_info.add_child(UiKit.label(map.level_range + ("   ◀ you are here" if here else ""), 18, Color(0.7, 0.8, 0.9)))
	if reason != "":
		var locked: Label = UiKit.label("Locked: " + reason, 18, Color(1.0, 0.65, 0.55))
		locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.add_child(locked)
	elif not map.is_town and not map.is_debug:
		_info.add_child(UiKit.label(_clear_text(map, _maps, character), 17, Color(0.7, 0.9, 0.7)))
	_add_section("Enemies")
	var any_enemy: bool = false
	for entry: Dictionary in map.enemy_spawns:
		var enemy: EnemyDef = MapCatalog.get_enemy(entry.get("enemy_id", &"") as StringName)
		if enemy != null:
			any_enemy = true
			_add_icon_row(enemy.tint, "%s  (Lv %d-%d)" % [enemy.display_name, enemy.level_min, enemy.level_max],
					"HP %d · EXP %d · drops %s" % [enemy.max_hp, enemy.exp_reward, ItemCatalog.get_stack_name(enemy.monster_drop_id) if enemy.monster_drop_id != &"" else "gear & gold"], false)
	if not any_enemy:
		_info.add_child(UiKit.label("  none", 16, Color(0.55, 0.58, 0.68)))
	_add_section("People")
	var givers: Array[StringName] = QuestGiverRules.get_givers_on_map(map.id)
	for giver_id: StringName in givers:
		_add_icon_row(Color(0.95, 0.8, 0.45), QuestGiverRules.get_giver_name(giver_id), "Quests and services", true)
	if givers.is_empty():
		_info.add_child(UiKit.label("  none", 16, Color(0.55, 0.58, 0.68)))
	_add_section("Gathering")
	for node_id: StringName in map.gather_node_ids:
		_add_icon_row(Color(0.5, 0.85, 0.45), GatherTable.get_display_name(node_id),
				"Yields %s" % ItemCatalog.get_stack_name(GatherTable.get_primary_material(node_id)), false)
	if map.gather_node_ids.is_empty():
		_info.add_child(UiKit.label("  none", 16, Color(0.55, 0.58, 0.68)))
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_child(spacer)
	var button: Button = UiKit.button("Teleport", 190.0)
	button.disabled = reason != "" or here
	button.tooltip_text = reason
	button.pressed.connect(_on_teleport.bind(map.id))
	_info.add_child(button)


func _add_section(text: String) -> void:
	_info.add_child(UiKit.label(text, 20, Color(1.0, 0.85, 0.5)))


func _add_icon_row(color: Color, text: String, tooltip: String, round_icon: bool) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.tooltip_text = tooltip
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	var icon: ColorRect = ColorRect.new()
	icon.color = color
	icon.custom_minimum_size = Vector2(26.0, 26.0)
	row.add_child(icon)
	row.add_child(UiKit.label(text, 17, Color(0.92, 0.94, 1.0)))
	_info.add_child(row)


## "Cleared 12/40 · opens Dewcap Glade" for the NEXT map's requirement.
func _clear_text(map: MapDef, maps: Array[MapDef], character: CharacterData) -> String:
	for next_map: MapDef in maps:
		if next_map.gate_map_id == map.id and next_map.gate_kills > 0:
			var have: int = character.map_kill_counts.get(map.id, 0)
			if have >= next_map.gate_kills:
				return "Cleared ✔ (%d monsters defeated)" % have
			return "Defeat monsters here to open %s: %d/%d" % [next_map.display_name, have, next_map.gate_kills]
	return "%d monsters defeated" % character.map_kill_counts.get(map.id, 0)


func _on_teleport(map_id: StringName) -> void:
	var game: GameWorld = get_parent() as GameWorld
	if game == null:
		return
	var reason: String = game.teleport_to(map_id)
	if reason != "":
		_status.text = reason


func _build_layout() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 220.0
	panel.offset_top = 40.0
	panel.offset_right = -220.0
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
	root.add_child(header)
	_title = UiKit.label("World Map", 30, Color(1.0, 0.9, 0.62))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var close_button: Button = UiKit.button("Close\n(M)", 130.0)
	close_button.pressed.connect(set_open.bind(false))
	header.add_child(close_button)
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 16)
	root.add_child(body)
	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.8, 0.72, 0.52, 0.18), 12, 0.0))
	body.add_child(map_frame)
	_graph = Control.new()
	_graph.custom_minimum_size = Vector2(700.0, 500.0)
	_graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph.clip_contents = true
	_graph.draw.connect(_draw_graph)
	_graph.resized.connect(_reposition_nodes)
	map_frame.add_child(_graph)
	var info_panel: PanelContainer = PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(430.0, 0.0)
	info_panel.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.1, 0.11, 0.16), 10, 14.0))
	body.add_child(info_panel)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override(&"separation", 6)
	info_panel.add_child(_info)
	_status = UiKit.label("", 22, Color(1.0, 0.6, 0.5))
	root.add_child(_status)
