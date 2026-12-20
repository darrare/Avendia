class_name BrewRecipeDef
extends Resource
## Immutable station recipe: Greenhollow Brewing Cauldron brews / transmutations
## (docs/GameplayFeatures/cauldron.md §D) and Crafting Bench Tab 2 synthesis
## (docs/GameplayFeatures/crafting_bench.md §B, catalysts.md). Exact tuning lives in .tres.

const REAGENT: StringName = &"REAGENT"
const TRANSMUTE: StringName = &"TRANSMUTE"
const POTION: StringName = &"POTION"
## Crafting Bench Tab 2: Monster Catalysts and Radiant / Prismatic Gems.
const SYNTHESIS: StringName = &"SYNTHESIS"

const STATION_CAULDRON: StringName = &"CAULDRON"
const STATION_BENCH: StringName = &"BENCH"

@export var id: StringName
@export var display_name: String
@export var category: StringName = REAGENT
@export var station: StringName = STATION_CAULDRON
@export var inputs: Dictionary[StringName, int] = {}
@export var output_id: StringName
@export var output_count: int = 1
## Gold per craft (0 = none).
@export var gold_cost: int = 0
## Base duration in seconds before speed upgrades / mastery bonuses.
@export var base_seconds: float = 6.0
## Alchemy Mastery (Cauldron) / Craftsmanship Mastery (Bench) level needed; 1 = available from the start.
@export var mastery_level: int = 1
## Mastery EXP awarded per completed craft (before upgrade bonuses).
@export var base_exp: float = 1.0
## True for the guided first brews (tutorial recipes available before any mastery unlock).
@export var is_tutorial: bool = false
## Transmutations use a fixed ratio: cauldron_mat_discount never applies.
@export var fixed_ratio: bool = false
## Liquid tint of the active cauldron bay (Cauldron recipes).
@export var liquid_color: Color = Color(0.45, 0.8, 0.5)
## LEGACY cauldron tier gate (Copper Kettle ... Astral Distillery); Phase 6 replaces tiers with
## Alchemy Mastery + station upgrades. Always 1 for generated recipes.
@export var required_tier: int = 1
