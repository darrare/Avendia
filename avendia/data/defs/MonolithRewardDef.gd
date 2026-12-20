class_name MonolithRewardDef
extends Resource
## One step on the Bestiary Monolith reward ladder (docs/GameplayFeatures/bestiary_monolith.md).
## Total account-wide Monolith Points unlock these cumulative passive buffs; steps never replace
## each other. CombatCalculator reads every reached step as an account-wide stat source.

@export var id: StringName
@export var display_name: String
## Total monolith_points needed to unlock this step.
@export var points_required: int = 1
## StatIds key granted (e.g. &"GOLD_FIND", &"DROP_RATE", &"DROP_RARITY", &"EXP_GAIN", &"STR").
@export var stat_key: StringName
## Value in the stat's own unit (fractions for percent stats, flat otherwise).
@export var value: float = 0.0
@export_multiline var description: String = ""
