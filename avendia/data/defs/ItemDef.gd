class_name ItemDef
extends Resource
## Immutable gear template (see docs/CONTENT_ITEMS_AFFIXES.md §1, §6, §7).
## The base value of each dropped/crafted ItemInstance is rolled between
## base_min and base_max on the luck-adjusted bell curve.

@export var id: StringName
@export var display_name: String
@export var slot_type: StringName ## &"slot_helmet", &"slot_mainhand", &"slot_ring" (fits both ring slots), ...
@export var required_archetype: StringName = &"" ## Class id (&"class_warrior"); empty = Universal
@export var zone_tier: int = 1 ## 1..4
@export var base_stat_type: StringName ## &"ARMOR", &"WEAPON_ATK", &"ALL_STATS", &"CRIT_CHANCE"
@export var base_min: float = 10.0
@export var base_max: float = 20.0
@export var gem_sockets: int = 0

@export_group("Runtime Extras")
## Unified Anvil recipe (material id -> count) and gold cost.
@export var craft_cost: Dictionary[StringName, int] = {}
@export var craft_gold: int = 0
## Zone-1 reagent consumed by Masterworking +1..+4 and milestones (+5); also the
## material salvage refunds for dropped (uncrafted) copies.
@export var masterwork_reagent_id: StringName = &""


## Percentage-typed base stats are stored as fractions (0.03 = 3%).
func is_percent_base() -> bool:
	return StatIds.is_percent(base_stat_type)
