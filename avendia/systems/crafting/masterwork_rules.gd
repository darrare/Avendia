class_name MasterworkRules
extends RefCounted
## Masterworking +1..+20 (100% success). Exponential reagents 1, 2, 4, 8 per zone
## tier (+1..+4 Zone 1, +6..+9 Zone 2, ...); every 5th level is a milestone that
## costs 1 zone catalyst + 10 reagents and spikes one random affix by +20%.
## Milestone rerolls cost 1 catalyst + gold and are never refunded.

const MILESTONE_INTERVAL: int = 5
const MILESTONE_REAGENTS: int = 10
const REROLL_GOLD: int = 200
## Zone 2-4 reagents/catalysts are placeholders until those zones ship (FUTURE_EXPANSION).
const ZONE_REAGENTS: Array[StringName] = [&"", &"mat_z2_reagent", &"mat_z3_reagent", &"mat_z4_reagent"]
const ZONE_CATALYSTS: Array[StringName] = [&"cat_verdant_essence", &"cat_z2_catalyst", &"cat_z3_catalyst", &"cat_z4_catalyst"]


## Zone tier (1..4) whose materials a target level uses.
static func get_zone_for_level(level: int) -> int:
	return clampi(ceili(float(level) / float(MILESTONE_INTERVAL)), 1, 4)


static func is_milestone(level: int) -> bool:
	return level > 0 and level % MILESTONE_INTERVAL == 0


static func get_reagent(def: ItemDef, zone: int) -> StringName:
	if zone <= 1:
		return def.masterwork_reagent_id
	return ZONE_REAGENTS[zone - 1]


static func get_catalyst(zone: int) -> StringName:
	return ZONE_CATALYSTS[clampi(zone, 1, 4) - 1]


## Materials for raising `item` to `target_level`.
static func get_cost(def: ItemDef, target_level: int) -> Dictionary[StringName, int]:
	var zone: int = get_zone_for_level(target_level)
	var reagent: StringName = get_reagent(def, zone)
	if is_milestone(target_level):
		return {get_catalyst(zone): 1, reagent: MILESTONE_REAGENTS}
	var step: int = target_level - (zone - 1) * MILESTONE_INTERVAL  # 1..4
	return {reagent: 1 << (step - 1)}


static func can_masterwork(account: AccountData, item: ItemInstance) -> String:
	if item.masterwork_level >= ItemInstance.MAX_MASTERWORK:
		return "Already +%d" % ItemInstance.MAX_MASTERWORK
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def == null:
		return "Unknown item"
	if not account.has_materials(get_cost(def, item.masterwork_level + 1)):
		return "Not enough materials"
	return ""


static func masterwork(account: AccountData, item: ItemInstance) -> String:
	var reason: String = can_masterwork(account, item)
	if reason != "":
		return reason
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	var cost: Dictionary[StringName, int] = get_cost(def, item.masterwork_level + 1)
	account.consume_materials(cost)
	item.add_invested(SalvageRules.refundable_only(cost))
	item.masterwork_level += 1
	if is_milestone(item.masterwork_level):
		item.add_spike(randi_range(0, item.standard_affixes.size() - 1) if not item.standard_affixes.is_empty() else -1)
	return ""


## milestone_number: 0 = the +5 spike, 1 = +10, ...
static func get_reroll_cost(milestone_number: int) -> Dictionary[StringName, int]:
	return {get_catalyst(milestone_number + 1): 1}


static func can_reroll(account: AccountData, item: ItemInstance, milestone_number: int) -> String:
	if milestone_number < 0 or milestone_number >= item.milestone_affix_indices.size():
		return "Milestone not reached"
	if item.standard_affixes.size() < 2:
		return "Needs 2+ affixes to reroll"
	if not account.has_materials(get_reroll_cost(milestone_number)):
		return "Not enough catalysts"
	if account.gold < REROLL_GOLD:
		return "Not enough gold"
	return ""


## Moves a milestone spike to a different random affix. The catalyst is consumed
## permanently (not added to invested materials, so salvage never refunds it).
static func reroll_milestone(account: AccountData, item: ItemInstance, milestone_number: int) -> String:
	var reason: String = can_reroll(account, item, milestone_number)
	if reason != "":
		return reason
	account.consume_materials(get_reroll_cost(milestone_number))
	account.spend_gold(REROLL_GOLD)
	var current: int = item.milestone_affix_indices[milestone_number]
	var choices: Array[int] = []
	for i: int in item.standard_affixes.size():
		if i != current:
			choices.append(i)
	item.move_spike(milestone_number, choices[randi() % choices.size()])
	return ""
