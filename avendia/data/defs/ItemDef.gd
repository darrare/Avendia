class_name ItemDef
extends Resource
## Immutable gear template (docs/GameplayFeatures/items_and_loot.md).
## The base value of each dropped/crafted ItemInstance is rolled between
## base_min and base_max on the luck-adjusted bell curve.

## How a template reaches the player (Zone 1 acquisition roster).
const ACQ_CRAFT: StringName = &"CRAFT" ## Crafting Bench only; never in a mob LootTable.
const ACQ_DROP: StringName = &"DROP" ## Mob / boss drops only; never at the Bench (chase items).
const ACQ_BOTH: StringName = &"BOTH" ## Core set: dropped and craftable.
const ACQ_QUEST: StringName = &"QUEST" ## Per-character quest reward only.

@export var id: StringName
@export var display_name: String
@export var slot_type: StringName ## &"slot_helmet", &"slot_mainhand", &"slot_ring" (fits both ring slots), ...
@export var required_archetype: StringName = &"" ## Class id (&"class_warrior"); empty = Universal
@export var zone_tier: int = 1 ## 1..4
@export var base_stat_type: StringName ## &"ARMOR", &"WEAPON_ATK", &"ALL_STATS", &"CRIT_CHANCE"
@export var base_min: float = 10.0
@export var base_max: float = 20.0
## Max Gem Sockets for the template (2 on Weapons / Chest / Amulet / Rings, 0 elsewhere).
@export var gem_sockets: int = 0
@export var acquisition_mode: StringName = ACQ_BOTH
## Fixed bonuses on top of the rolled base (chase items): e.g. { &"MOVE_SPEED": 0.1 }. Never rolled.
@export var implicit_stats: Dictionary[StringName, float] = {}
@export_multiline var description: String = ""

@export_group("Runtime Extras")
## Crafting Bench recipe (material id -> count) and gold cost. Empty for DROP / QUEST items.
@export var craft_cost: Dictionary[StringName, int] = {}
@export var craft_gold: int = 0
## Zone-1 band reagent consumed by Masterworking (Anvil) for this template.
@export var masterwork_reagent_id: StringName = &""


func is_craftable() -> bool:
	return acquisition_mode == ACQ_CRAFT or acquisition_mode == ACQ_BOTH


func is_droppable() -> bool:
	return acquisition_mode == ACQ_DROP or acquisition_mode == ACQ_BOTH


## Percentage-typed base stats are stored as fractions (0.03 = 3%).
func is_percent_base() -> bool:
	return StatIds.is_percent(base_stat_type)
