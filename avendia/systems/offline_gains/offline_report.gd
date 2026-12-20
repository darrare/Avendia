class_name OfflineReport
extends RefCounted
## Result of one character's offline simulation. EXP, level-ups and potion use are
## already committed to the character; the loot below is only credited when the
## Loot Fountain's physical drops are picked up.

## Gold is split into at most this many fountain piles.
const MAX_GOLD_PILES: int = 5

var character_id: String = ""
var character_name: String = ""
var elapsed_seconds: int = 0
var was_capped: bool = false
var cap_seconds: int = EfficiencyRates.BASE_OFFLINE_CAP_SECONDS
var focus: StringName = AutoWorkflow.FOCUS_COMBAT
var kills: int = 0
var gather_ticks: int = 0
var exp_gained: int = 0
var start_level: int = 1
var end_level: int = 1
var gold: int = 0
var stacks: Dictionary[StringName, int] = {}
var gear: Array[ItemInstance] = []
## Loot that would not have fit in the Shared Bag and was left behind.
var overflow_count: int = 0
var potions_consumed: Dictionary[StringName, int] = {}
## Zone Scrap banked by Field Auto-Salvage (ground-filtered drops) during the simulation.
var auto_salvaged: Dictionary[StringName, int] = {}


func get_levels_gained() -> int:
	return end_level - start_level


func get_stack_total() -> int:
	var total: int = 0
	for stack_id: StringName in stacks:
		total += stacks[stack_id]
	return total


func get_potions_total() -> int:
	var total: int = 0
	for potion_id: StringName in potions_consumed:
		total += potions_consumed[potion_id]
	return total


## True if there is anything for the fountain to throw.
func has_loot() -> bool:
	return gold > 0 or not stacks.is_empty() or not gear.is_empty()


## Fountain contents: gear first (so rarities lead the burst), then stacks, then gold piles.
func to_payloads() -> Array[LootPayload]:
	var payloads: Array[LootPayload] = []
	for item: ItemInstance in gear:
		payloads.append(LootPayload.gear(item))
	for stack_id: StringName in stacks:
		payloads.append(LootPayload.stack(stack_id, stacks[stack_id]))
	if gold > 0:
		var piles: int = clampi(floori(float(gold) / 50.0), 1, MAX_GOLD_PILES)
		var share: int = floori(float(gold) / float(piles))
		for i: int in piles:
			payloads.append(LootPayload.gold(gold - share * (piles - 1) if i == piles - 1 else share))
	return payloads
