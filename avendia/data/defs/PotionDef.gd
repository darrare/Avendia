class_name PotionDef
extends Resource
## Immutable Auto-Potion template (see docs/CONTENT_ITEMS_AFFIXES.md §4, §7).

const KIND_BUFF: StringName = &"BUFF" ## Timed stat bonus; the next dose starts when one ends.
const KIND_HEAL: StringName = &"HEAL" ## Instant heal fired below the auto-heal threshold (or with H).

@export var id: StringName ## e.g. &"pot_atk_t1"
@export var kind: StringName = KIND_BUFF
@export var heal_amount: int = 0 ## Flat HP restored (HEAL kind); stronger draughts come with later zones
@export var heal_cooldown: float = 8.0 ## Seconds between heals (HEAL kind)
@export var display_name: String
@export var rank: int = 1
@export var duration_seconds: float = 300.0
@export var stat_bonuses: Dictionary[StringName, float] = {} ## e.g. { &"FLAT_ATK": 6.0 }
@export var craft_cost: Dictionary[StringName, int] = {} ## Brewed at Greenhollow Cauldrons (Phase 5A)
