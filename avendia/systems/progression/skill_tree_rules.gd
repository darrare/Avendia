class_name SkillTreeRules
extends RefCounted
## Pure allocation rules for a class skill tree (no UI, no scene access).
## Every rule is driven by SkillNodeDef data (max_rank, exclusive_group_id,
## prerequisite_node_ids), so any tree size works unchanged.

enum Result {
	OK,
	UNKNOWN_NODE,
	MAXED,
	NO_POINTS,
	EXCLUSIVE_LOCKED,
	MISSING_PREREQUISITE,
	RESPEC_LOCKED,
	NOT_ALLOCATED,
	REQUIRED_BY_OTHER,
	INVALID_LOADOUT,
}


static func find_node(class_def: ClassJobDef, node_id: StringName) -> SkillNodeDef:
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.id == node_id:
			return node
	return null


## The allocated node that shares this node's exclusive group, if any.
static func get_exclusive_blocker(class_def: ClassJobDef, loadout: SpecLoadout, node: SkillNodeDef) -> SkillNodeDef:
	if node.exclusive_group_id == &"":
		return null
	for other: SkillNodeDef in class_def.tree_nodes:
		if other != null and other != node and other.exclusive_group_id == node.exclusive_group_id and loadout.get_rank(other.id) > 0:
			return other
	return null


static func get_missing_prerequisites(loadout: SpecLoadout, node: SkillNodeDef) -> Array[StringName]:
	var missing: Array[StringName] = []
	for prerequisite_id: StringName in node.prerequisite_node_ids:
		if loadout.get_rank(prerequisite_id) <= 0:
			missing.append(prerequisite_id)
	return missing


## Allocated nodes that list this node as a prerequisite.
static func get_dependents(class_def: ClassJobDef, loadout: SpecLoadout, node: SkillNodeDef) -> Array[SkillNodeDef]:
	var dependents: Array[SkillNodeDef] = []
	for other: SkillNodeDef in class_def.tree_nodes:
		if other != null and loadout.get_rank(other.id) > 0 and other.prerequisite_node_ids.has(node.id):
			dependents.append(other)
	return dependents


static func can_rank_up(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout, node_id: StringName) -> Result:
	var node: SkillNodeDef = find_node(class_def, node_id)
	if node == null:
		return Result.UNKNOWN_NODE
	if loadout.get_rank(node.id) >= node.max_rank:
		return Result.MAXED
	if get_exclusive_blocker(class_def, loadout, node) != null:
		return Result.EXCLUSIVE_LOCKED
	if not get_missing_prerequisites(loadout, node).is_empty():
		return Result.MISSING_PREREQUISITE
	if character.get_unspent_skill_points(loadout) <= 0:
		return Result.NO_POINTS
	return Result.OK


## Refunding is a respec: free anywhere, except during an active boss fight.
static func can_rank_down(class_def: ClassJobDef, loadout: SpecLoadout, node_id: StringName, respec_locked: bool) -> Result:
	var node: SkillNodeDef = find_node(class_def, node_id)
	if node == null:
		return Result.UNKNOWN_NODE
	if respec_locked:
		return Result.RESPEC_LOCKED
	var rank: int = loadout.get_rank(node.id)
	if rank <= 0:
		return Result.NOT_ALLOCATED
	if rank == 1 and not get_dependents(class_def, loadout, node).is_empty():
		return Result.REQUIRED_BY_OTHER
	return Result.OK


static func rank_up(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout, node_id: StringName) -> Result:
	var result: Result = can_rank_up(class_def, character, loadout, node_id)
	if result == Result.OK:
		loadout.set_rank(node_id, loadout.get_rank(node_id) + 1)
	return result


static func rank_down(class_def: ClassJobDef, loadout: SpecLoadout, node_id: StringName, respec_locked: bool) -> Result:
	var result: Result = can_rank_down(class_def, loadout, node_id, respec_locked)
	if result == Result.OK:
		loadout.set_rank(node_id, loadout.get_rank(node_id) - 1)
	return result


## Free full respec of one loadout.
static func reset_loadout(loadout: SpecLoadout, respec_locked: bool) -> Result:
	if respec_locked:
		return Result.RESPEC_LOCKED
	loadout.clear()
	return Result.OK


static func switch_loadout(character: CharacterData, index: int, respec_locked: bool) -> Result:
	if index < 0 or index >= character.spec_loadouts.size():
		return Result.INVALID_LOADOUT
	if respec_locked:
		return Result.RESPEC_LOCKED
	character.active_loadout_index = index
	return Result.OK


static func describe(result: Result) -> String:
	match result:
		Result.OK:
			return ""
		Result.UNKNOWN_NODE:
			return "Unknown node"
		Result.MAXED:
			return "Max rank reached"
		Result.NO_POINTS:
			return "No skill points left"
		Result.EXCLUSIVE_LOCKED:
			return "Locked: the other modifier of this skill is chosen"
		Result.MISSING_PREREQUISITE:
			return "Requires a connected node first"
		Result.RESPEC_LOCKED:
			return "Respec is locked during boss fights"
		Result.NOT_ALLOCATED:
			return "No ranks to refund"
		Result.REQUIRED_BY_OTHER:
			return "Another node depends on this one"
		Result.INVALID_LOADOUT:
			return "Invalid loadout"
	return ""
