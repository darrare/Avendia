class_name BrewRecipeDef
extends Resource
## Immutable Greenhollow Brewing Cauldron recipe (docs/CONTENT_ZONE1.md §2).

const REAGENT: StringName = &"REAGENT"
const TRANSMUTE: StringName = &"TRANSMUTE"
const POTION: StringName = &"POTION"

@export var id: StringName
@export var display_name: String
@export var category: StringName = REAGENT
@export var inputs: Dictionary[StringName, int] = {}
@export var output_id: StringName
@export var output_count: int = 1
## Cauldron tier (1..4) needed to brew this.
@export var required_tier: int = 1
