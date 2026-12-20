class_name ClassJobDef
extends Resource
## Immutable class/job template (docs/Classes/class_rules.md). Never mutate at runtime.

@export var id: StringName ## e.g. &"class_warrior"
## 1st Job Web id (&"tree_warrior_t1"); Tabs 2 / 3 add &"tree_<class>_t2" / &"_t3" in later zones.
@export var tree_id: StringName = &""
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


## The Basic or active SkillDef with this id (null if the class has none).
func find_skill(skill_id: StringName) -> SkillDef:
	if skill_id == &"":
		return null
	if basic_skill != null and basic_skill.id == skill_id:
		return basic_skill
	for skill: SkillDef in active_skills:
		if skill != null and skill.id == skill_id:
			return skill
	return null


## Default (class-order) skill of a hotbar slot; the live bar is SpecLoadout.equipped_skills.
func get_skill_for_slot(slot: int) -> SkillDef:
	if slot == 0:
		return basic_skill
	if slot >= 1 and slot <= active_skills.size():
		return active_skills[slot - 1]
	return null
