class_name QuestDef
extends Resource
## Immutable quest template (docs/CONTENT_ZONE1.md §7, extended with several
## objectives and unlock flags granted on accept or on turn-in).

const ORANGE: StringName = &"ORANGE_MAIN"
const YELLOW: StringName = &"YELLOW_SIDE"
const BLUE: StringName = &"BLUE_REPEAT"
## Account-wide multi-step chain ("Legacy" quests). The final step grants +1 skill point
## to every current and future character.
const TEAL: StringName = &"TEAL_LEGACY"

## Display colour per quest type (tracker, log, dialogs and overhead markers).
static func get_type_color(type: StringName) -> Color:
	match type:
		YELLOW:
			return Color(1.0, 0.9, 0.3)
		BLUE:
			return Color(0.45, 0.7, 1.0)
		TEAL:
			return Color(0.25, 0.85, 0.8)
	return Color(1.0, 0.62, 0.2)


@export var id: StringName
@export var title: String
@export_multiline var description: String = ""
@export var quest_type: StringName = ORANGE
## NPC / station / board that offers the quest (&"" = nobody: only auto_accept).
@export var giver_id: StringName = &""
## Where it is turned in (&"" = same as the giver; &"AUTO" = completes itself).
@export var turn_in_id: StringName = &""
## Accepted automatically (tutorial) when the player enters this map.
@export var discover_map_id: StringName = &""
@export var auto_accept: bool = false
## Teal chains: quests sharing a chain_id are done in chain_step order.
@export var chain_id: StringName = &""
@export var chain_step: int = 0
@export var required_level: int = 1
@export var prerequisite_quest_id: StringName = &""
## More quests that must ALL be finished too (a chain can need several quests first).
@export var extra_prerequisite_ids: Array[StringName] = []
@export var objectives: Array[QuestObjectiveDef] = []
@export var reward_exp: int = 100
@export var reward_gold: int = 50
@export var reward_items: Dictionary[StringName, int] = {}
## Flags granted the moment the quest is accepted (features the quest itself needs).
@export var accept_unlock_flags: Array[StringName] = []
## Flags granted on turn-in.
@export var reward_unlock_flags: Array[StringName] = []
## Yellow rewards (per character).
@export var reward_skill_points: int = 0
@export var reward_belt_slot: bool = false
## Blue: chance (0..1) of one bonus item.
@export var bonus_item_id: StringName = &""
@export var bonus_item_chance: float = 0.0
## Orange boss quest: listed but not completable until Phase 5C.
@export var coming_soon: bool = false


func get_turn_in_id() -> StringName:
	return turn_in_id if turn_in_id != &"" else giver_id


func completes_itself() -> bool:
	return turn_in_id == &"AUTO"


## Orange, Teal and Blue quests are shared by the whole account.
func is_account_wide() -> bool:
	return quest_type != YELLOW
