class_name TalentEffects
extends RefCounted
## Snapshot of what a character's active spec loadout grants:
## - summed stat modifiers from every allocated rank (bridge passives),
## - ability tags unlocked by allocated nodes (modifiers),
## - per-skill overrides from generic node params (resource_delta, charges).
## Rebuilt whenever the loadout, class or level changes.

var stat_modifiers: Dictionary[StringName, float] = {}
var _tag_nodes: Dictionary[StringName, SkillNodeDef] = {}
var _allocated_skill_nodes: Array[SkillNodeDef] = []


static func build(class_def: ClassJobDef, loadout: SpecLoadout) -> TalentEffects:
	var effects: TalentEffects = TalentEffects.new()
	if class_def == null or loadout == null:
		return effects
	for node: SkillNodeDef in class_def.tree_nodes:
		if node == null:
			continue
		var rank: int = mini(loadout.get_rank(node.id), node.max_rank)
		if rank <= 0:
			continue
		for stat_id: StringName in node.stat_modifiers_per_rank:
			effects.stat_modifiers[stat_id] = effects.stat_modifiers.get(stat_id, 0.0) + node.stat_modifiers_per_rank[stat_id] * float(rank)
		for tag: StringName in node.ability_tag_unlocks:
			effects._tag_nodes[tag] = node
		if node.target_skill_id != &"":
			effects._allocated_skill_nodes.append(node)
	return effects


func has_tag(tag: StringName) -> bool:
	return _tag_nodes.has(tag)


## A param of the node that unlocked `tag` (default when the tag is not unlocked).
func get_tag_param(tag: StringName, key: StringName, default_value: float) -> float:
	var node: SkillNodeDef = _tag_nodes.get(tag, null)
	return node.get_param(key, default_value) if node != null else default_value


## Effective resource_delta of a skill after any allocated modifier override.
func get_resource_delta(skill: SkillDef) -> float:
	for node: SkillNodeDef in _get_skill_nodes(skill.id):
		if node.params.has(&"resource_delta"):
			return node.params[&"resource_delta"]
	return skill.resource_delta


func get_max_charges(skill_id: StringName) -> int:
	var charges: int = 1
	for node: SkillNodeDef in _get_skill_nodes(skill_id):
		charges = maxi(charges, roundi(node.get_param(&"charges", 1.0)))
	return charges


func _get_skill_nodes(skill_id: StringName) -> Array[SkillNodeDef]:
	var result: Array[SkillNodeDef] = []
	for node: SkillNodeDef in _allocated_skill_nodes:
		if node.target_skill_id == skill_id:
			result.append(node)
	return result
