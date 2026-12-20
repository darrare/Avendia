class_name MaterialDef
extends Resource
## Immutable stackable crafting/gathering/monster material. Its category decides where
## "Deposit All Materials" files it in the Account Material Storage Bank and the fixed
## Category -> Tier display order (docs/data_ids.md §1).

const CATEGORY_HERBS: StringName = &"HERBS"
const CATEGORY_RARE_HERBS: StringName = &"RARE_HERBS"
const CATEGORY_LOGS: StringName = &"LOGS"
const CATEGORY_RARE_TIMBER: StringName = &"RARE_TIMBER"
const CATEGORY_ORES: StringName = &"ORES"
const CATEGORY_GEMS: StringName = &"GEMS"
const CATEGORY_BARS: StringName = &"BARS"
const CATEGORY_REAGENTS: StringName = &"CRAFTED_REAGENTS"
const CATEGORY_MONSTER: StringName = &"MONSTER_DROPS"
const CATEGORY_CATALYSTS: StringName = &"MONSTER_CATALYSTS"
const CATEGORY_ESSENCES: StringName = &"ZONE_ESSENCES"

## Storage Bank display order (index + 1 = the "Order" column in data_ids.md §1).
const CATEGORIES: Array[StringName] = [CATEGORY_HERBS, CATEGORY_RARE_HERBS, CATEGORY_LOGS, CATEGORY_RARE_TIMBER,
		CATEGORY_ORES, CATEGORY_GEMS, CATEGORY_BARS, CATEGORY_REAGENTS, CATEGORY_MONSTER, CATEGORY_CATALYSTS,
		CATEGORY_ESSENCES]
const CATEGORY_NAMES: Array[String] = ["Herbs", "Rare Herbs", "Logs", "Rare Timber / Sap", "Ores", "Gems & Fragments",
		"Bars", "Crafted Reagents", "Monster Drops", "Monster Catalysts", "Zone Essences (MW Cores)"]

@export var id: StringName
@export var display_name: String
@export var category: StringName = CATEGORY_HERBS
@export var zone_tier: int = 1
## Position inside the category, lowest tier first (gems: fragment, then family by tier).
@export var tier: int = 1
## Global storage sort key (Category -> Tier), assigned by the generator so the order is data.
@export var sort_order: int = 0
@export_multiline var description: String = ""

@export_group("Catalysts")
## Monster Catalyst tier I..V (1..5); 0 for every non-catalyst material.
@export var catalyst_tier: int = 0
## Unique stat-family lock key (&"gel", &"spore", &"wood", &"pollen", &"amber").
@export var stat_family: StringName = &""
## Standard affixes this catalyst may guarantee (the player picks 1 per catalyst).
@export var target_affix_ids: Array[StringName] = []
## Multiplier on the guaranteed affix roll (docs/GameplayFeatures/catalysts.md table).
@export var catalyst_power_mult: float = 1.0
## Roll-percentile floor of the guaranteed affix (0.0 = Tier I .. 0.95 = Tier V).
@export var catalyst_floor: float = 0.0
## Rarity Upgrade Chance each slotted catalyst adds on the Crafting Bench.
@export var rarity_bonus: float = 0.0

@export_group("Gems")
## Stat a socketed gem grants (e.g. &"CRIT_CHANCE"); &"" for every non-gem.
@export var gem_stat_key: StringName = &""
@export var gem_stat_value: float = 0.0


static func get_category_name(category_id: StringName) -> String:
	var index: int = CATEGORIES.find(category_id)
	return CATEGORY_NAMES[index] if index >= 0 else String(category_id)


static func get_category_index(category_id: StringName) -> int:
	var index: int = CATEGORIES.find(category_id)
	return index if index >= 0 else CATEGORIES.size()


func is_catalyst() -> bool:
	return category == CATEGORY_CATALYSTS


func is_essence() -> bool:
	return category == CATEGORY_ESSENCES


## Catalysts and Zone Essences are never refunded by Salvage.
func is_never_refunded() -> bool:
	return is_catalyst() or is_essence()
