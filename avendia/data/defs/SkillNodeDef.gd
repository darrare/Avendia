class_name SkillNodeDef
extends Resource
## Immutable skill-tree node template (see docs/CONTENT_CLASSES.md §3).
## Everything the skill tree UI draws (layout, clusters, exclusivity, prerequisites)
## comes from these fields, so trees can grow to 26 nodes without UI code changes.

@export var id: StringName ## e.g. &"mod_cleave_tremor" or &"pas_war_str"
@export var display_name: String
@export_multiline var description: String
@export var node_type: StringName ## &"MODIFIER" or &"BRIDGE_PASSIVE"
@export var target_skill_id: StringName = &"" ## Set for MODIFIER nodes
@export var exclusive_group_id: StringName = &"" ## Nodes sharing a group ID lock each other out
@export var max_rank: int = 1 ## 1 for MODIFIER, 3 for BRIDGE_PASSIVE
@export var prerequisite_node_ids: Array[StringName] = []
@export var ui_grid_pos: Vector2i = Vector2i.ZERO ## Layout position in Cluster Skill Tree UI
@export var stat_modifiers_per_rank: Dictionary[StringName, float] = {} ## e.g. { &"STR_PCT": 0.04 }
@export var ability_tag_unlocks: Array[StringName] = [] ## e.g. [&"TREMOR_GROUND", &"TWIN_COMETS"]

@export_group("Runtime Extras")
## Tuning read by the target skill's behavior while this node is allocated.
## Generic keys applied by TalentEffects for any skill:
##   resource_delta: replaces the target skill's resource_delta (cost < 0, gain > 0)
##   charges:        number of cooldown charges for the target skill
## Other keys are skill-specific (see the behaviors in systems/combat/skills/).
@export var params: Dictionary[StringName, float] = {}


func get_param(key: StringName, default_value: float) -> float:
	return params.get(key, default_value)


func is_modifier() -> bool:
	return node_type == &"MODIFIER"
