class_name SkillTreeCanvas
extends Control
## Lays out and connects one Job Web tab purely from SkillNodeDef data:
## - position:      graph_pos (web units; the canvas scales by CELL, grows to fit and pans),
## - tabs:          only nodes whose job_tier == the shown tab are drawn,
## - links:         every prerequisite is drawn as a web strand (lit once allocated),
## - exclusivity:   nodes sharing exclusive_group_id get "OR" markers,
## - node types:    ROOT / ACTIVE_SKILL squares, MODIFIER rounded squares, MILESTONE gold-rimmed
##                  keystones and STAT_BRIDGE circles (see SkillTreeNodeButton).
## Tabs 2 and 3 have no nodes yet (they arrive with later zones) and show a placeholder.

signal node_selected(node_id: StringName)
signal learn_requested(node_id: StringName)
signal refund_requested(node_id: StringName)

const CELL: Vector2 = Vector2(150.0, 150.0)
const MARGIN: Vector2 = Vector2(60.0, 60.0)
const LINE_COLOR: Color = Color(0.45, 0.48, 0.6, 0.9)
const ACTIVE_LINE_COLOR: Color = Color(1.0, 0.85, 0.35, 0.95)

var class_def: ClassJobDef
var tab: int = 1
var buttons: Dictionary[StringName, SkillTreeNodeButton] = {}
var _ranks: Dictionary[StringName, int] = {}
var _placeholder: Label


func build(new_class_def: ClassJobDef, new_tab: int = 1) -> void:
	class_def = new_class_def
	tab = new_tab
	for child: Node in get_children():
		child.queue_free()
	buttons.clear()
	_placeholder = null
	var extent: Vector2 = Vector2.ZERO
	for node: SkillNodeDef in class_def.tree_nodes:
		if node == null or node.job_tier != tab:
			continue
		var button: SkillTreeNodeButton = SkillTreeNodeButton.new()
		button.setup(node, _get_tint(node))
		button.position = get_node_rect(node).position
		# PASS lets wheel events over a node reach the viewport (zoom); clicks still work.
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.selected.connect(node_selected.emit)
		button.learn_requested.connect(learn_requested.emit)
		button.refund_requested.connect(refund_requested.emit)
		add_child(button)
		buttons[node.id] = button
		extent = extent.max(button.position + SkillTreeNodeButton.SIZE)
	if buttons.is_empty():
		_placeholder = Label.new()
		_placeholder.add_theme_font_size_override("font_size", 28)
		_placeholder.add_theme_color_override("font_color", Color(0.72, 0.75, 0.85))
		_placeholder.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_placeholder.position = Vector2(80.0, 120.0)
		_placeholder.custom_minimum_size = Vector2(760.0, 0.0)
		_placeholder.size = Vector2(760.0, 300.0)
		var requirement: Vector2i = SkillTreeRules.get_tab_requirement(tab)
		_placeholder.text = "Job Web Tab %d arrives in a future zone update.\n\nIt opens at Lv. %d once %d points are spent in the earlier tabs." % [tab, requirement.x, requirement.y]
		add_child(_placeholder)
		extent = Vector2(900.0, 460.0)
	custom_minimum_size = extent + MARGIN
	queue_redraw()


## Called by the panel after every change; `ranks` is the active loadout.
func set_ranks(ranks: Dictionary[StringName, int]) -> void:
	_ranks = ranks
	queue_redraw()


func get_node_rect(node: SkillNodeDef) -> Rect2:
	var cell_origin: Vector2 = MARGIN + Vector2(node.graph_pos) * CELL
	return Rect2(cell_origin, SkillTreeNodeButton.SIZE)


func get_skill(skill_id: StringName) -> SkillDef:
	return class_def.find_skill(skill_id)


func _get_tint(node: SkillNodeDef) -> Color:
	var skill: SkillDef = get_skill(node.target_skill_id if node.target_skill_id != &"" else node.unlocks_skill_id)
	if skill != null:
		return skill.hud_color
	return class_def.resource_color


# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	if class_def == null:
		return
	_draw_prerequisites()
	_draw_exclusive_markers()


func _draw_exclusive_markers() -> void:
	var group_ids: Array[StringName] = []
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.job_tier == tab and node.exclusive_group_id != &"" and not group_ids.has(node.exclusive_group_id):
			group_ids.append(node.exclusive_group_id)
	var font: Font = get_theme_default_font()
	for group_id: StringName in group_ids:
		var members: Array[SkillNodeDef] = []
		for node: SkillNodeDef in class_def.tree_nodes:
			if node != null and node.job_tier == tab and node.exclusive_group_id == group_id:
				members.append(node)
		members.sort_custom(func(first: SkillNodeDef, second: SkillNodeDef) -> bool: return first.graph_pos < second.graph_pos)
		for i: int in range(1, members.size()):
			var a: Rect2 = get_node_rect(members[i - 1])
			var b: Rect2 = get_node_rect(members[i])
			var mid: Vector2 = (a.get_center() + b.get_center()) * 0.5
			draw_string(font, mid + Vector2(-20.0, 7.0), "OR", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 18, Color(0.85, 0.87, 0.95))


func _draw_prerequisites() -> void:
	for node: SkillNodeDef in class_def.tree_nodes:
		if node == null:
			continue
		if node.job_tier != tab:
			continue
		for prerequisite_id: StringName in node.prerequisites:
			var prerequisite: SkillNodeDef = SkillTreeRules.find_node(class_def, prerequisite_id)
			if prerequisite == null or prerequisite.job_tier != tab:
				continue
			var lit: bool = _ranks.get(prerequisite_id, 0) > 0 or prerequisite.node_type == SkillNodeDef.ROOT_SKILL
			draw_line(get_node_rect(prerequisite).get_center(), get_node_rect(node).get_center(), ACTIVE_LINE_COLOR if lit else LINE_COLOR, 3.0)
