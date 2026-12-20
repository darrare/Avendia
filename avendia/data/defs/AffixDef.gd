class_name AffixDef
extends Resource
## Immutable affix template: standard stat affixes (Buckets A/B/C) and Legendary
## Efficiency Affixes (docs/GameplayFeatures/affixes.md).
## Percentage stats use fractions: tier1 0.03..0.07 = +3%..+7%.

@export var id: StringName
@export var display_name: String
@export var stat_key: StringName ## Maps directly to StatIds / CombatCalculator keys
@export var is_legendary_efficiency: bool = false
@export var tier1_min: float = 0.0
@export var tier1_max: float = 0.0
@export var zone_scaling_mode: StringName = &"LINEAR" ## &"LINEAR" (1x..3x) or &"TEMPO" (1x..1.75x)
## Slot eligibility from the affix table. Template slot ids (&"slot_ring" fits both ring slots).
## Empty = eligible on all 10 slots (Bucket A) when `rollable_on_gear` is true.
@export var allowed_slots: Array[StringName] = []
## False for affixes with no gear pool (affix_cdr is Amethyst-gem-backed, an optional pool).
@export var rollable_on_gear: bool = true
## Exclusive affixes (MOVE_SPEED, JUMP_HEIGHT, AOE_RADIUS) never roll outside `allowed_slots`.
@export var is_exclusive: bool = false

@export_group("Runtime Extras")
@export_multiline var description: String = ""
## Legendary affixes tied to one class (e.g. Seismic Overdrive); empty = universal.
@export var required_archetype: StringName = &""
## Legendary tuning read by the effect code (amounts, durations, cooldowns).
@export var params: Dictionary[StringName, float] = {}

const LINEAR_SCALING: Array[float] = [1.0, 1.5, 2.2, 3.0]
const TEMPO_SCALING: Array[float] = [1.0, 1.25, 1.5, 1.75]


func get_zone_multiplier(zone_tier: int) -> float:
	var table: Array[float] = TEMPO_SCALING if zone_scaling_mode == &"TEMPO" else LINEAR_SCALING
	return table[clampi(zone_tier, 1, table.size()) - 1]


func get_param(key: StringName, default_value: float) -> float:
	return params.get(key, default_value)


## True when this affix may roll on `slot_type`.
func allows_slot(slot_type: StringName) -> bool:
	if not rollable_on_gear:
		return false
	return allowed_slots.is_empty() or allowed_slots.has(slot_type)
