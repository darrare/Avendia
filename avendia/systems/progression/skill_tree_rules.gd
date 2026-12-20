class_name SkillTreeRules
extends RefCounted
## Pure allocation rules for a class skill tree (no UI, no scene access).
## Every rule is driven by SkillNodeDef data (max_rank, exclusive_group_id,
## prerequisites, job_tier), so any tree size works unchanged.
##
## Job Web tabs (docs/Classes/class_rules.md §3): Tab 1 is always open; Tab 2 needs Lv. 20 and
## 20 points spent in Tab 1; Tab 3 needs Lv. 40 and 40 points spent across Tabs 1 and 2.

const TAB_2_LEVEL: int = 20
const TAB_2_POINTS: int = 20
const TAB_3_LEVEL: int = 40
const TAB_3_POINTS: int = 40
const JOB_TABS: int = 3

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
	TAB_LOCKED,
	GATE_REQUIRED,
	SKILL_NOT_UNLOCKED,
	INVALID_SLOT,
}


static func find_node(class_def: ClassJobDef, node_id: StringName) -> SkillNodeDef:
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.id == node_id:
			return node
	return null


## Points spent in one Job Web tab (job_tier).
static func get_spent_in_tier(class_def: ClassJobDef, loadout: SpecLoadout, tier: int) -> int:
	var total: int = 0
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.job_tier == tier:
			total += loadout.get_rank(node.id)
	return total


## Points that must already be spent in earlier tabs, and the character Level, to open `tier`.
static func get_tab_requirement(tier: int) -> Vector2i:
	match tier:
		2:
			return Vector2i(TAB_2_LEVEL, TAB_2_POINTS)
		3:
			return Vector2i(TAB_3_LEVEL, TAB_3_POINTS)
	return Vector2i.ZERO


static func is_tab_unlocked(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout, tier: int) -> bool:
	if tier <= 1:
		return true
	var requirement: Vector2i = get_tab_requirement(tier)
	var earlier_points: int = 0
	for earlier: int in range(1, tier):
		earlier_points += get_spent_in_tier(class_def, loadout, earlier)
	return character.level >= requirement.x and earlier_points >= requirement.y


## The allocated node that shares this node's exclusive group, if any.
static func get_exclusive_blocker(class_def: ClassJobDef, loadout: SpecLoadout, node: SkillNodeDef) -> SkillNodeDef:
	if node.exclusive_group_id == &"":
		return null
	for other: SkillNodeDef in class_def.tree_nodes:
		if other != null and other != node and other.exclusive_group_id == node.exclusive_group_id and loadout.get_rank(other.id) > 0:
			return other
	return null


## Allocated rank of a node. The ROOT_SKILL node (free Basic skill at Lv. 1) always counts as 1.
static func get_effective_rank(loadout: SpecLoadout, node: SkillNodeDef) -> int:
	if node.node_type == SkillNodeDef.ROOT_SKILL:
		return maxi(loadout.get_rank(node.id), 1)
	return loadout.get_rank(node.id)


static func _is_allocated(class_def: ClassJobDef, loadout: SpecLoadout, node_id: StringName) -> bool:
	var node: SkillNodeDef = find_node(class_def, node_id)
	return node != null and get_effective_rank(loadout, node) > 0


## Web connectivity: a node unlocks once ANY of its prerequisites is allocated (an empty list
## is a web entry point). Returns the full list while none is allocated, else empty.
static func get_missing_prerequisites(class_def: ClassJobDef, loadout: SpecLoadout, node: SkillNodeDef) -> Array[StringName]:
	var missing: Array[StringName] = []
	for prerequisite_id: StringName in node.prerequisites:
		if _is_allocated(class_def, loadout, prerequisite_id):
			return []
		missing.append(prerequisite_id)
	return missing


## Allocated nodes that would lose ALL their connections if this node were refunded.
static func get_dependents(class_def: ClassJobDef, loadout: SpecLoadout, node: SkillNodeDef) -> Array[SkillNodeDef]:
	var dependents: Array[SkillNodeDef] = []
	for other: SkillNodeDef in class_def.tree_nodes:
		if other == null or loadout.get_rank(other.id) <= 0 or not other.prerequisites.has(node.id):
			continue
		var other_anchors: int = 0
		for prerequisite_id: StringName in other.prerequisites:
			if prerequisite_id != node.id and _is_allocated(class_def, loadout, prerequisite_id):
				other_anchors += 1
		if other_anchors == 0:
			dependents.append(other)
	return dependents


static func can_rank_up(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout, node_id: StringName) -> Result:
	var node: SkillNodeDef = find_node(class_def, node_id)
	if node == null:
		return Result.UNKNOWN_NODE
	if get_effective_rank(loadout, node) >= node.max_rank:
		return Result.MAXED
	if not is_tab_unlocked(class_def, character, loadout, node.job_tier):
		return Result.TAB_LOCKED
	if get_exclusive_blocker(class_def, loadout, node) != null:
		return Result.EXCLUSIVE_LOCKED
	if not get_missing_prerequisites(class_def, loadout, node).is_empty():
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
	if node.node_type == SkillNodeDef.ROOT_SKILL:
		return Result.REQUIRED_BY_OTHER  # the free Basic skill can never be refunded
	var rank: int = loadout.get_rank(node.id)
	if rank <= 0:
		return Result.NOT_ALLOCATED
	if rank == 1 and not get_dependents(class_def, loadout, node).is_empty():
		return Result.REQUIRED_BY_OTHER
	if _breaks_tab_gate(class_def, loadout, node):
		return Result.GATE_REQUIRED
	return Result.OK


## Refunding a point must not leave a later tab holding nodes whose point gate it no longer meets.
static func _breaks_tab_gate(class_def: ClassJobDef, loadout: SpecLoadout, node: SkillNodeDef) -> bool:
	var earlier_points: int = 0
	for tier: int in range(1, JOB_TABS):
		earlier_points += get_spent_in_tier(class_def, loadout, tier) - (1 if node.job_tier == tier else 0)
		if node.job_tier <= tier and get_spent_in_tier(class_def, loadout, tier + 1) > 0 and earlier_points < get_tab_requirement(tier + 1).y:
			return true
	return false


static func rank_up(class_def: ClassJobDef, character: CharacterData, loadout: SpecLoadout, node_id: StringName) -> Result:
	var result: Result = can_rank_up(class_def, character, loadout, node_id)
	if result == Result.OK:
		loadout.set_rank(node_id, loadout.get_rank(node_id) + 1)
		var node: SkillNodeDef = find_node(class_def, node_id)
		if node.node_type == SkillNodeDef.ACTIVE_SKILL:
			auto_equip(class_def, loadout, node.unlocks_skill_id)
	return result


static func rank_down(class_def: ClassJobDef, loadout: SpecLoadout, node_id: StringName, respec_locked: bool) -> Result:
	var result: Result = can_rank_down(class_def, loadout, node_id, respec_locked)
	if result == Result.OK:
		loadout.set_rank(node_id, loadout.get_rank(node_id) - 1)
		var node: SkillNodeDef = find_node(class_def, node_id)
		if node.node_type == SkillNodeDef.ACTIVE_SKILL and loadout.get_rank(node_id) <= 0:
			var slot: int = loadout.find_equipped_slot(node.unlocks_skill_id)
			if slot >= 1:
				loadout.set_equipped(slot, &"")
	return result


# --- Hotbar (equipped_skills) ---------------------------------------------------------

## True once the loadout has allocated the ACTIVE_SKILL node that unlocks `skill_id`
## (the Basic skill is always unlocked).
static func is_skill_unlocked(class_def: ClassJobDef, loadout: SpecLoadout, skill_id: StringName) -> bool:
	if class_def.basic_skill != null and class_def.basic_skill.id == skill_id:
		return true
	for node: SkillNodeDef in class_def.tree_nodes:
		if node != null and node.node_type == SkillNodeDef.ACTIVE_SKILL and node.unlocks_skill_id == skill_id:
			return loadout.get_rank(node.id) > 0
	return false


## Places a freshly learned skill in its class-order slot (1..4), else the first empty slot.
## A no-op when it is already on the bar or the bar is full.
static func auto_equip(class_def: ClassJobDef, loadout: SpecLoadout, skill_id: StringName) -> void:
	if skill_id == &"" or loadout.find_equipped_slot(skill_id) >= 1:
		return
	var preferred: int = 1
	for i: int in class_def.active_skills.size():
		if class_def.active_skills[i] != null and class_def.active_skills[i].id == skill_id:
			preferred = i + 1
	if preferred < SpecLoadout.HOTBAR_SLOTS and loadout.get_equipped(preferred) == &"":
		loadout.set_equipped(preferred, skill_id)
		return
	for slot: int in range(1, SpecLoadout.HOTBAR_SLOTS):
		if loadout.get_equipped(slot) == &"":
			loadout.set_equipped(slot, skill_id)
			return


## Makes the bar valid: slot 0 holds the Basic skill, locked-out skills leave the bar, and a
## pre-Phase 2 loadout gets its allocated ACTIVE skills placed once.
static func sync_equipped(class_def: ClassJobDef, loadout: SpecLoadout) -> void:
	loadout.set_equipped(0, class_def.basic_skill.id if class_def.basic_skill != null else &"")
	for slot: int in range(1, SpecLoadout.HOTBAR_SLOTS):
		var skill_id: StringName = loadout.get_equipped(slot)
		if skill_id != &"" and (class_def.find_skill(skill_id) == null or not is_skill_unlocked(class_def, loadout, skill_id)):
			loadout.set_equipped(slot, &"")
	if loadout.needs_equip_migration:
		loadout.needs_equip_migration = false
		for skill: SkillDef in class_def.active_skills:
			if skill != null and is_skill_unlocked(class_def, loadout, skill.id):
				auto_equip(class_def, loadout, skill.id)


## Puts an unlocked skill on hotbar slot 1..4 (swapping with whatever is there). Free outside
## boss fights.
static func equip_skill(class_def: ClassJobDef, loadout: SpecLoadout, skill_id: StringName, slot: int, respec_locked: bool) -> Result:
	if respec_locked:
		return Result.RESPEC_LOCKED
	if slot < 1 or slot >= SpecLoadout.HOTBAR_SLOTS:
		return Result.INVALID_SLOT
	if class_def.find_skill(skill_id) == null or skill_id == class_def.basic_skill.id or not is_skill_unlocked(class_def, loadout, skill_id):
		return Result.SKILL_NOT_UNLOCKED
	var current_slot: int = loadout.find_equipped_slot(skill_id)
	var displaced: StringName = loadout.get_equipped(slot)
	if current_slot >= 1:
		loadout.set_equipped(current_slot, displaced)
	loadout.set_equipped(slot, skill_id)
	return Result.OK


static func unequip_skill(loadout: SpecLoadout, slot: int, respec_locked: bool) -> Result:
	if respec_locked:
		return Result.RESPEC_LOCKED
	if slot < 1 or slot >= SpecLoadout.HOTBAR_SLOTS:
		return Result.INVALID_SLOT
	loadout.set_equipped(slot, &"")
	return Result.OK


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
		Result.TAB_LOCKED:
			return "This Job Web tab is still locked"
		Result.GATE_REQUIRED:
			return "A later Job Web tab needs this point"
		Result.SKILL_NOT_UNLOCKED:
			return "Unlock this skill in the Job Web first"
		Result.INVALID_SLOT:
			return "Invalid hotbar slot"
	return ""
