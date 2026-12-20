class_name PotionDef
extends Resource
## Immutable Auto-Potion template (docs/data_ids.md §2, docs/GameplayFeatures/bank_and_potions.md).
## Brew costs live on the BrewRecipeDef that outputs the potion.

const KIND_BUFF: StringName = &"BUFF" ## Timed stat bonus; the next dose starts when one ends.
const KIND_HEAL: StringName = &"HEAL" ## Flat-HP heal fired below the auto-heal threshold (or with H).

@export var id: StringName ## e.g. &"pot_might_1"
@export var kind: StringName = KIND_BUFF
@export var heal_amount: int = 0 ## Flat HP restored (HEAL kind): +60 / +180
@export var heal_cooldown: float = 3.0 ## Seconds between heals (HEAL kind)
@export var display_name: String
@export var rank: int = 1
## Same-family Rank I + Rank II potions stack freely on the belt (&"might", &"swift", ...).
@export var family: StringName = &""
@export var duration_seconds: float = 900.0 ## 15 min base duration for buff potions
@export var stat_bonuses: Dictionary[StringName, float] = {} ## e.g. { &"FLAT_ATK": 12.0 }
## Mira's convenience-vendor price in gold (0 = not sold).
@export var vendor_price: int = 0
@export_multiline var description: String = ""
