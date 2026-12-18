class_name MaterialDef
extends Resource
## Immutable stackable crafting/gathering/monster material. Its category decides
## where "Deposit All Materials" files it in the Account Material Storage Bank.

const CATEGORY_HERBS: StringName = &"HERBS_ESSENCES"
const CATEGORY_TIMBER: StringName = &"TIMBER_PLANKS"
const CATEGORY_ORES: StringName = &"ORES_BARS"
const CATEGORY_HIDES: StringName = &"HIDES_TROPHIES"
const CATEGORY_MONSTER: StringName = &"MONSTER_DROPS"
const CATEGORY_CATALYSTS: StringName = &"CATALYSTS"
## Storage Bank display order and names (docs/CONTENT_ITEMS_AFFIXES.md §5).
const CATEGORIES: Array[StringName] = [CATEGORY_HERBS, CATEGORY_TIMBER, CATEGORY_ORES, CATEGORY_HIDES, CATEGORY_MONSTER, CATEGORY_CATALYSTS]
const CATEGORY_NAMES: Array[String] = ["Herbs & Essences", "Timber & Planks", "Ores & Bars", "Hides & Trophies", "Monster Drops", "Masterwork & Reroll Catalysts"]

@export var id: StringName
@export var display_name: String
@export var category: StringName = CATEGORY_HERBS
@export var zone_tier: int = 1
@export_multiline var description: String = ""
## Catalysts are never refunded by salvage.
@export var is_catalyst: bool = false


static func get_category_name(category_id: StringName) -> String:
	var index: int = CATEGORIES.find(category_id)
	return CATEGORY_NAMES[index] if index >= 0 else String(category_id)
