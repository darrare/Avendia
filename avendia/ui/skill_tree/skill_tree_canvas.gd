class_name SkillTreeCanvas
extends Control
## Lays out and connects a class tree purely from SkillNodeDef data:
## - position:      ui_grid_pos (any grid size; the canvas grows to fit),
## - clusters:      MODIFIER nodes sharing target_skill_id get a framed cluster
##                  headed by that skill,
## - exclusivity:   nodes sharing exclusive_group_id get "OR" markers,
## - bridges:       BRIDGE_PASSIVE nodes on a row form a spine linked to the
##                  clusters above it,
## - prerequisites: prerequisite_node_ids are drawn as links.
## Expanding a tree (e.g. to 26 nodes) only needs new .tres data.

signal node_selected(node_id: StringName)
signal learn_requested(node_id: StringName)
signal refund_requested(node_id: StringName)

const CELL: Vector2 = Vector2(150.0, 200.0)
const MARGIN: Vector2 = Vector2(36.0, 78.0)
const CLUSTER_PAD: float = 14.0
const HEADER_HEIGHT: float = 40.0
const LINE_COLOR: Color = Color(0.45, 0.48, 0.6, 0.9)
const ACTIVE_LINE_COLOR: Color = Color(1.0, 0.85, 0.35, 0.95)

var class_def: ClassJobDef
var buttons: Dictionary[StringName, SkillTreeNodeButton] = {}
var _ranks: Dictionary[StringName, int] = {}


func build(new_class_def: ClassJobDef) -> void:
	class_def = new_class_def
	for child: Node in get_children():
		child.queue_free()
	buttons.clear()
	var extent: Vector2 = Vector2.ZERO
	for node: SkillNodeDef in class_def.tree_nodes:
		if node == null:
			continue
		var button: SkillTreeNodeButton = SkillTreeNodeButton.new()
		button.setup(node, _get_tint(node))
		button.position = get_node_rect(node).position
		button.selected.connect(node_selected.emit)
		button.learn_requested.connect(learn_requested.emit)
		button.refund_requested.connect(refund_requested.emit)
		add_child(button)
		buttons[node.id] = button
		extent = extent.max(button.position + SkillTreeNodeButton.SIZE)
	custom_minimum_size = extent + MARGIN
	queue_redraw()


## Called by the panel after every change; `ranks` is the active loadout.
func set_ranks(ranks: Dictionary[StringName, int]) -> void:
	_ranks = ranks
	queue_redraw()


func get_node_rect(node: SkillNodeDef) -> Rect2:
	var cell_origin: Vector2 = MARGIN + Vector2(node.ui_grid_pos) * CELL
	return Rect2(cell_origin, SkillTreeNodeButton.SIZE)


func get_skill(skill_id: StringName) -> SkillDef:
	if class_def.basic_skill != null and class_def.basic_skill.id == skill_id:
		return class_def.basic_skill
	for skill: SkillDef in class_def.active_skills:
		if skill != null and skill.id == skill_id:
			return skill
	return null


func _get_tint(node: SkillNodeDef) -> Color:
	var skill: SkillDef = get_skill(node.target_skill_id)
	if skill != null:
		return skill.hud_color
	return class_def.resource_color


# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	if class_def == null:
		return
	var clusters: Dictionary[StringName, Rect2] = _get_cluster_rects()
	_draw_bridges(clusters)
	_draw_prerequisites()
	for skill_id: StringName in clusters:
		_draw_cluster(skill_id, clusters[skill_id])
	_draw_exclusive_markers()


func _get_cluster_rects() -> Dictionary[StringName, Rect2]:
	var rects: Dictionary[StringName, Rect2] = {}
	for node: SkillNodeDef in class_def.tree_nodes:
		if node == null or not node.is_modifier() or node.target_skill_id == &"":
			continue
		var rect: Rect2 = get_node_rect(node)
		rects[node.target_skill_id] = rects[node.target_skill_id].merge(rect) if rects.has(node.target_skill_id) else rect
	for skill_id: StringName in rects:
		var grown: Rect2 = rects[skill_id].grow(CLUSTER_PAD)
		grown.position.y -= HEADER_HEIGHT
		grown.size.y += HEADER_HEIGHT
		rects[skill_id] = grown
	return rects


func _draw_cluster(skill_id: StringName, rect: Rect2) -> void:
	var skill: SkillDef = get_skill(skill_id)
	var color: Color = skill.hud_color if skill != null else LINE_COLOR
	var invested: bool = false
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.target_skill_id == skill_id and _ranks.get(node.id, 0) > 0:
			invested = true
	draw_rect(rect, Color(color, 0.12 if invested else 0.06), true)
	draw_rect(rect, Color(color, 0.9 if invested else 0.45), false, 3.0)
	var font: Font = get_theme_default_font()
	var title: String = skill.display_name if skill != null else String(skill_id)
	if skill != null and skill.hud_glyph != "":
		title = "%s  %s" % [skill.hud_glyph, title]
	draw_string(font, rect.position + Vector2(12.0, 28.0), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 20, color.lightened(0.35))
	draw_string(font, rect.position + Vector2(12.0, 28.0), "Pick 1", HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 24.0, 15, Color(0.75, 0.77, 0.85))


func _draw_exclusive_markers() -> void:
	var group_ids: Array[StringName] = []
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.exclusive_group_id != &"" and not group_ids.has(node.exclusive_group_id):
			group_ids.append(node.exclusive_group_id)
	var font: Font = get_theme_default_font()
	for group_id: StringName in group_ids:
		var members: Array[SkillNodeDef] = []
		for node: SkillNodeDef in class_def.tree_nodes:
			if node != null and node.exclusive_group_id == group_id:
				members.append(node)
		members.sort_custom(func(first: SkillNodeDef, second: SkillNodeDef) -> bool: return first.ui_grid_pos < second.ui_grid_pos)
		for i: int in range(1, members.size()):
			var a: Rect2 = get_node_rect(members[i - 1])
			var b: Rect2 = get_node_rect(members[i])
			var mid: Vector2 = (a.get_center() + b.get_center()) * 0.5
			draw_string(font, mid + Vector2(-20.0, 7.0), "OR", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 18, Color(0.85, 0.87, 0.95))


func _draw_bridges(clusters: Dictionary[StringName, Rect2]) -> void:
	var rows: Array[int] = _get_bridge_rows()
	for row: int in rows:
		var spine_y: float = _spine_y(row)
		var min_x: float = INF
		var max_x: float = -INF
		var lit: bool = false
		for node: SkillNodeDef in class_def.tree_nodes:
			if node == null or node.node_type != &"BRIDGE_PASSIVE" or node.ui_grid_pos.y != row:
				continue
			var center_x: float = get_node_rect(node).get_center().x
			min_x = minf(min_x, center_x)
			max_x = maxf(max_x, center_x)
			lit = lit or _ranks.get(node.id, 0) > 0
		# Each cluster links down to the nearest passive spine below it.
		for skill_id: StringName in clusters:
			var frame: Rect2 = clusters[skill_id]
			if frame.end.y >= spine_y or _nearest_spine_below(rows, frame.end.y) != row:
				continue
			var x: float = frame.get_center().x
			min_x = minf(min_x, x)
			max_x = maxf(max_x, x)
			draw_line(Vector2(x, frame.end.y), Vector2(x, spine_y), ACTIVE_LINE_COLOR if lit else LINE_COLOR, 3.0)
		draw_line(Vector2(min_x, spine_y), Vector2(max_x, spine_y), ACTIVE_LINE_COLOR if lit else LINE_COLOR, 4.0)


func _get_bridge_rows() -> Array[int]:
	var rows: Array[int] = []
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.node_type == &"BRIDGE_PASSIVE" and not rows.has(node.ui_grid_pos.y):
			rows.append(node.ui_grid_pos.y)
	return rows


func _spine_y(row: int) -> float:
	return MARGIN.y + float(row) * CELL.y + SkillTreeNodeButton.SIZE.y * 0.5


func _nearest_spine_below(rows: Array[int], y: float) -> int:
	var best_row: int = -1
	var best_y: float = INF
	for row: int in rows:
		var spine_y: float = _spine_y(row)
		if spine_y > y and spine_y < best_y:
			best_y = spine_y
			best_row = row
	return best_row


func _draw_prerequisites() -> void:
	for node: SkillNodeDef in class_def.tree_nodes:
		if node == null:
			continue
		for prerequisite_id: StringName in node.prerequisite_node_ids:
			var prerequisite: SkillNodeDef = SkillTreeRules.find_node(class_def, prerequisite_id)
			if prerequisite == null:
				continue
			var lit: bool = _ranks.get(prerequisite_id, 0) > 0
			draw_line(get_node_rect(prerequisite).get_center(), get_node_rect(node).get_center(), ACTIVE_LINE_COLOR if lit else LINE_COLOR, 3.0)
