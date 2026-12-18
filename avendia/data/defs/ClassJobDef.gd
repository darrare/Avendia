class_name ClassJobDef
extends Resource
## Immutable class/job template (see docs/CONTENT_CLASSES.md §3). Never mutate at runtime.

@export var id: StringName ## e.g. &"class_warrior"
@export var display_name: String
@export var tier: int = 1 ## 1 = Base (Launch), 2 = 2nd Job (Future), 3 = 3rd Job (Future)
@export var parent_job_id: StringName = &""
@export var primary_damage_stat: StringName ## &"STR" or &"INT"
@export var resource_type: StringName ## &"RAGE", &"MANA", &"COMBO", &"FOCUS"
@export var max_resource: float = 100.0
@export var starting_resource: float = 0.0 ## 0 for Warrior, 100 for Mage
@export var passive_regen_per_sec: float = 0.0 ## 0.0 Warrior, 3.33 Mage
@export var decay_per_sec: float = 0.0 ## 8.0 Warrior out-of-combat, 0.0 Mage
@export var basic_skill: SkillDef
@export var active_skills: Array[SkillDef] = []
@export var tree_nodes: Array[SkillNodeDef] = []
@export var advancement_job_ids: Array[StringName] = [] ## Empty at launch

@export_group("Runtime Extras")
## Seconds without dealing/taking damage before decay_per_sec applies.
@export var decay_delay: float = 0.0
## Resource gained when taking damage (Warrior Rage: +8) and its internal cooldown.
@export var resource_on_damage_taken: float = 0.0
@export var resource_on_damage_taken_icd: float = 0.0
## Starting allocation of the 5 universal core stats (keys: STR, DEX, INT, WIS, VIT).
## Visible starting points only: every class uses identical stat formulas.
@export var starting_core_stats: Dictionary[StringName, int] = {}
@export var hud_color: Color = Color.WHITE
@export var resource_color: Color = Color.WHITE


func get_skill_for_slot(slot: int) -> SkillDef:
	if slot == 0:
		return basic_skill
	if slot >= 1 and slot <= active_skills.size():
		return active_skills[slot - 1]
	return null
