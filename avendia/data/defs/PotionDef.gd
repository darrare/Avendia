class_name PotionDef
extends Resource
## Immutable Auto-Potion template (see docs/CONTENT_ITEMS_AFFIXES.md §4, §7).

@export var id: StringName ## e.g. &"pot_atk_t1"
@export var display_name: String
@export var rank: int = 1
@export var duration_seconds: float = 300.0
@export var stat_bonuses: Dictionary[StringName, float] = {} ## e.g. { &"FLAT_ATK": 6.0 }
@export var craft_cost: Dictionary[StringName, int] = {} ## Brewed at Greenhollow Cauldrons (Phase 5A)
