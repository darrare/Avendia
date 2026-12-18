class_name SkillDef
extends Resource
## Immutable skill template (see docs/CONTENT_CLASSES.md §3). Never mutate at runtime.

@export var id: StringName ## e.g. &"skill_warrior_cleave"
@export var display_name: String
@export_multiline var description: String
@export var is_basic: bool = false
@export var is_finisher: bool = false
@export var resource_delta: float = 0.0 ## Negative = cost, Positive = generation
@export var cooldown: float = 0.0
@export var damage_coeff: float = 1.0 ## 0.0 for non-damaging utility skills like Aether Surge
@export var damage_type: StringName ## &"PHYSICAL" or &"MAGICAL"
@export var hitbox_size: Vector2 = Vector2(120, 80)
## Hitbox centre relative to the player's feet; x is mirrored by facing.
@export var hitbox_offset: Vector2 = Vector2(60, 0)
@export var usable_midair: bool = true
@export var modifier_node_ids: Array[StringName] = [] ## 2 mutually exclusive modifiers in VS (expandable to 3)

@export_group("Runtime Extras")
## Base animation lock in seconds (scaled by Attack/Cast Speed). 0 = instant, no lock.
@export var lock_duration: float = 0.0
## Seconds into the lock when the hit lands (scaled with the lock).
@export var strike_time: float = 0.0
@export var hud_glyph: String = ""
@export var hud_color: Color = Color.WHITE
## Multi-hit skills: each further hit of the SAME cast on a target stacks its
## floating number one row higher. A new cast always starts at the base point.
@export var stack_damage_numbers: bool = true
## Skill-specific tuning read by its SkillBehavior (dash distance, buff values, ...).
@export var params: Dictionary[StringName, float] = {}


func get_cost() -> float:
	return maxf(0.0, -resource_delta)


func get_param(key: StringName, default_value: float) -> float:
	return params.get(key, default_value)
