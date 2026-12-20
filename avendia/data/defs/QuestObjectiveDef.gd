class_name QuestObjectiveDef
extends Resource
## One objective of a QuestDef (e.g. "Harvest 10 Sunpetals").

const KILL: StringName = &"KILL"
const GATHER: StringName = &"GATHER"
const BREW: StringName = &"BREW"
const CRAFT: StringName = &"CRAFT"
const MASTERWORK: StringName = &"MASTERWORK"
const REACH_LEVEL: StringName = &"REACH_LEVEL"
const SPEND_SKILL_POINT: StringName = &"SPEND_SKILL_POINT"
const AUTO_SECONDS: StringName = &"AUTO_SECONDS"
const EQUIP_POTION: StringName = &"EQUIP_POTION"
const TURN_IN_ITEM: StringName = &"TURN_IN_ITEM"
const BOSS: StringName = &"BOSS"
## target_id = a map id the character must have entered.
const VISIT_MAP: StringName = &"VISIT_MAP"

@export var objective_type: StringName = KILL
## Enemy / material / potion id, or &"" for "any".
@export var target_id: StringName = &""
@export var target_count: int = 1
@export var description: String = ""
## TURN_IN_ITEM: the items are spent on turn-in.
@export var consume_on_turn_in: bool = false
