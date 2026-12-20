class_name SkillNodeDef
extends Resource
## Immutable Job Web node template (docs/Classes/class_rules.md §4). Every node costs 1 point
## (single rank). Everything the skill tree UI draws (web layout, clusters, exclusivity,
## prerequisites) comes from these fields, so webs can grow without UI code changes.

const ROOT_SKILL: StringName = &"ROOT_SKILL" ## Lv. 1 free Basic skill (the web's root).
const ACTIVE_SKILL: StringName = &"ACTIVE_SKILL" ## Unlocks a hotbar skill (`unlocks_skill_id`).
const MODIFIER: StringName = &"MODIFIER" ## Mutually exclusive upgrade of one active skill.
const STAT_BRIDGE: StringName = &"STAT_BRIDGE" ## Flat web stat / utility node.
const MILESTONE: StringName = &"MILESTONE" ## Outer-rim keystone (powerful trade-off).

@export var id: StringName ## e.g. &"mod_cleave_tremor" or &"node_war_off_1"
@export var display_name: String
@export_multiline var description: String
@export var node_type: StringName = STAT_BRIDGE
## 1 / 2 / 3: which Job Web tab the node lives on (Tab 2 and 3 expand in later zones).
@export var job_tier: int = 1
## The SkillDef this ROOT_SKILL / ACTIVE_SKILL node unlocks (&"" for every other type).
@export var unlocks_skill_id: StringName = &""
## The skill a MODIFIER upgrades (&"" for every other type).
@export var target_skill_id: StringName = &""
## Nodes sharing a group ID lock each other out (the 3 modifiers of one skill).
@export var exclusive_group_id: StringName = &""
## A node can be allocated once ANY listed prerequisite is allocated (empty = a web entry point).
@export var prerequisites: Array[StringName] = []
## Position on the web canvas (arbitrary units; the canvas scales and pans).
@export var graph_pos: Vector2 = Vector2.ZERO
@export var stat_modifiers_per_rank: Dictionary[StringName, float] = {} ## e.g. { &"STR": 6.0 }
@export var ability_tag_unlocks: Array[StringName] = [] ## e.g. [&"TREMOR_GROUND", &"TWIN_COMETS"]

@export_group("Runtime Extras")
## Every node costs exactly 1 point; kept so ranked UI/rules code has one number to read.
@export var max_rank: int = 1
## Tuning read by the target skill's behavior while this node is allocated.
## Generic keys applied by TalentEffects for any skill:
##   resource_delta: replaces the target skill's resource_delta (cost < 0, gain > 0)
##   charges:        number of cooldown charges for the target skill
## Other keys are skill-specific (see the behaviors in systems/combat/skills/).
@export var params: Dictionary[StringName, float] = {}


func get_param(key: StringName, default_value: float) -> float:
	return params.get(key, default_value)


func is_modifier() -> bool:
	return node_type == MODIFIER


func is_active_skill() -> bool:
	return node_type == ACTIVE_SKILL or node_type == ROOT_SKILL


func is_stat_bridge() -> bool:
	return node_type == STAT_BRIDGE


func is_milestone() -> bool:
	return node_type == MILESTONE
