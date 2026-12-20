class_name QuestGiverRules
extends RefCounted
## Who offers and takes quests. A "giver" is an NPC, a town station or the bounty board
## (QuestDef.giver_id / turn_in_id). The overhead `!` (a quest is available) and `?`
## (a quest is ready to turn in) indicators and the QuestDialog come from here.

const INDICATOR_OFFER: StringName = &"!"
const INDICATOR_READY: StringName = &"?"

## giver id -> { "name": display name, "map": map id }.
const GIVERS: Dictionary[StringName, Dictionary] = {
	&"npc_z0_instructor": {"name": "Instructor", "map": &"map_z0_m1"},
	&"npc_z0_healer": {"name": "Healer", "map": &"map_z0_m2"},
	&"npc_z0_gatherer": {"name": "Gatherer", "map": &"map_z0_m3"},
	&"npc_z0_pathfinder": {"name": "Pathfinder", "map": &"map_z0_m4"},
	&"npc_z0_apprentice": {"name": "Pathfinder's Apprentice", "map": &"map_z0_m4"},
	&"npc_z0_herald": {"name": "Herald", "map": &"map_z0_m5"},
	&"npc_tobin": {"name": "Farmer Tobin", "map": &"map_z1_m1"},
	&"npc_wren": {"name": "Orchard Keeper Wren", "map": &"map_z1_m2"},
	&"station_cauldron": {"name": "Brewing Cauldrons", "map": &"map_z1_town"},
	&"npc_hal": {"name": "Blacksmith Hal", "map": &"map_z1_town"},
	&"npc_mira": {"name": "Herbalist Mira", "map": &"map_z1_town"},
	&"npc_rowan": {"name": "Elder Rowan", "map": &"map_z1_town"},
	&"board_bounty": {"name": "Bounty Board", "map": &"map_z1_town"},
	&"npc_banker": {"name": "Banker Odell", "map": &"map_z1_town"},
	&"npc_elm": {"name": "Warden Elm", "map": &"map_z1_m3"},
}


static func get_giver_name(giver_id: StringName) -> String:
	var entry: Dictionary = GIVERS.get(giver_id, {})
	return str(entry.get("name", String(giver_id)))


static func get_giver_map(giver_id: StringName) -> StringName:
	var entry: Dictionary = GIVERS.get(giver_id, {})
	return StringName(str(entry.get("map", "")))


## Ids of the givers standing on `map_id` (World Map tooltips).
static func get_givers_on_map(map_id: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in GIVERS:
		if get_giver_map(id) == map_id:
			result.append(id)
	return result


## Quests this giver can hand out right now (not accepted/finished, level and prerequisites met).
static func get_offers(giver_id: StringName, account: AccountData, character: CharacterData) -> Array[QuestDef]:
	var result: Array[QuestDef] = []
	for def: QuestDef in QuestCatalog.get_by_giver(giver_id):
		if def.giver_id != giver_id or def.quest_type == QuestDef.BLUE or def.completes_itself():
			continue
		if QuestRules.can_accept(def, account, character) == "":
			result.append(def)
	return result


## Active (or Blue) quests whose objectives are done and that are turned in here.
static func get_ready(giver_id: StringName, account: AccountData, character: CharacterData) -> Array[QuestDef]:
	var result: Array[QuestDef] = []
	for def: QuestDef in QuestCatalog.get_by_giver(giver_id):
		if def.get_turn_in_id() != giver_id or def.completes_itself() or def.coming_soon:
			continue
		if not QuestRules.is_turn_in_ready(def, account, character):
			continue
		if def.quest_type == QuestDef.BLUE and not QuestRules.is_blue_available(def, account, character):
			continue
		result.append(def)
	return result


## Active quests turned in here that are not finished yet (shown as progress).
static func get_in_progress(giver_id: StringName, account: AccountData, character: CharacterData) -> Array[QuestDef]:
	var result: Array[QuestDef] = []
	for def: QuestDef in QuestCatalog.get_by_giver(giver_id):
		if def.get_turn_in_id() != giver_id or def.quest_type == QuestDef.BLUE or def.completes_itself():
			continue
		if QuestRules.is_active(def, account, character) and not QuestRules.is_complete(def, account, character):
			result.append(def)
	return result


## True when the giver has anything to say about quests right now (offer, hand-in or
## progress). A shopkeeper with nothing to discuss opens the shop straight away.
static func has_quest_business(giver_id: StringName, account: AccountData, character: CharacterData) -> bool:
	if character == null:
		return false
	if not get_ready(giver_id, account, character).is_empty() or not get_offers(giver_id, account, character).is_empty() \
			or not get_in_progress(giver_id, account, character).is_empty():
		return true
	for def: QuestDef in QuestCatalog.get_by_giver(giver_id):
		if QuestRules.is_blue_available(def, account, character):
			return true
	return false


## "?" when something can be turned in, "!" when something can be accepted, else "".
static func get_indicator(giver_id: StringName, account: AccountData, character: CharacterData) -> StringName:
	if account == null or character == null:
		return &""
	if not get_ready(giver_id, account, character).is_empty():
		return INDICATOR_READY
	if not get_offers(giver_id, account, character).is_empty():
		return INDICATOR_OFFER
	return &""


## Where to go next for the Quest Tracker: the first giver (by quest order) that has
## an offer or a ready turn-in. Returns { "giver": id, "text": hint } or {}.
static func get_next_hint(account: AccountData, character: CharacterData) -> Dictionary:
	if character == null:
		return {}
	for def: QuestDef in QuestCatalog.get_all():
		if def.quest_type == QuestDef.BLUE:
			continue
		if QuestRules.is_turn_in_ready(def, account, character):
			var turn_in: StringName = def.get_turn_in_id()
			return {"giver": turn_in, "text": "Turn in \"%s\" to %s (%s)" % [def.title, get_giver_name(turn_in), _map_name(turn_in)]}
		if def.giver_id != &"" and QuestRules.can_accept(def, account, character) == "" and not def.coming_soon:
			return {"giver": def.giver_id, "text": "Talk to %s (%s) about \"%s\"" % [get_giver_name(def.giver_id), _map_name(def.giver_id), def.title]}
	return {}


static func get_giver_map_name(giver_id: StringName) -> String:
	return _map_name(giver_id)


static func _map_name(giver_id: StringName) -> String:
	var map: MapDef = MapCatalog.get_map(get_giver_map(giver_id))
	return map.display_name if map != null else "?"
