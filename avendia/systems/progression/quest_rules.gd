class_name QuestRules
extends RefCounted
## Pure quest logic (docs/CONTENT_ZONE1.md §5): availability, objective progress,
## completion and rewards. State lives in the account's QuestLog (Orange, Blue) and
## each character's Yellow QuestProgressStore. AccountManager wraps these with signals.

## Kills a character must make on a map before the NEXT map opens for it.
## (Per-map thresholds live on the gated MapDef as gate_map_id / gate_kills.)


## The store holding this quest's accept/progress state (Blue has none).
static func get_store(def: QuestDef, account: AccountData, character: CharacterData) -> QuestProgressStore:
	if def.quest_type == QuestDef.ORANGE or def.quest_type == QuestDef.TEAL:
		return account.quest_store
	if def.quest_type == QuestDef.YELLOW and character != null:
		return character.quest_log.yellow
	return null


## Where "heard about it" is recorded (Blue quests have no accept/progress store).
static func get_discovery_store(def: QuestDef, account: AccountData, character: CharacterData) -> QuestProgressStore:
	if def.quest_type == QuestDef.YELLOW:
		return character.quest_log.yellow if character != null else null
	return account.quest_store


## Shown in the Quest Log: accepted, finished or offered by an NPC the player has met.
static func is_discovered(def: QuestDef, account: AccountData, character: CharacterData) -> bool:
	var store: QuestProgressStore = get_discovery_store(def, account, character)
	return store != null and store.is_discovered(def.id)


## Objectives done and the quest can be handed in (Blue needs no accept).
static func is_turn_in_ready(def: QuestDef, account: AccountData, character: CharacterData) -> bool:
	if def.quest_type != QuestDef.BLUE and not is_active(def, account, character):
		return false
	return is_complete(def, account, character)


## Current value of one objective (clamped to its target).
static func get_current(def: QuestDef, index: int, account: AccountData, character: CharacterData) -> int:
	var objective: QuestObjectiveDef = def.objectives[index]
	var value: int = 0
	match objective.objective_type:
		QuestObjectiveDef.REACH_LEVEL:
			value = character.level if character != null else 0
		QuestObjectiveDef.VISIT_MAP:
			value = 1 if character != null and character.visited_maps.has(objective.target_id) else 0
		QuestObjectiveDef.EQUIP_POTION:
			if character != null:
				for slot: PotionBeltSlot in character.potion_belt:
					if slot.get_counts().has(objective.target_id):
						value = 1
				if character.heal_slot_id == objective.target_id and character.heal_slot_count > 0:
					value = 1
		QuestObjectiveDef.TURN_IN_ITEM:
			value = account.get_material_count(objective.target_id)
		QuestObjectiveDef.KILL:
			if def.quest_type == QuestDef.BLUE:
				value = account.active_quest_log.get_banked_kills(objective.target_id)
			else:
				value = _stored(def, index, account, character)
		_:
			value = _stored(def, index, account, character)
	return mini(value, objective.target_count)


static func _stored(def: QuestDef, index: int, account: AccountData, character: CharacterData) -> int:
	var store: QuestProgressStore = get_store(def, account, character)
	return store.get_progress(def.id, index) if store != null else 0


static func is_complete(def: QuestDef, account: AccountData, character: CharacterData) -> bool:
	if def.objectives.is_empty():
		return false
	for i: int in def.objectives.size():
		if get_current(def, i, account, character) < def.objectives[i].target_count:
			return false
	return true


static func is_done(def: QuestDef, account: AccountData, character: CharacterData) -> bool:
	var store: QuestProgressStore = get_store(def, account, character)
	return store != null and store.is_completed(def.id)


static func is_active(def: QuestDef, account: AccountData, character: CharacterData) -> bool:
	var store: QuestProgressStore = get_store(def, account, character)
	return store != null and store.is_active(def.id)


## "" when `def` can be accepted now, else the reason.
static func can_accept(def: QuestDef, account: AccountData, character: CharacterData) -> String:
	if def.quest_type == QuestDef.BLUE:
		return "Blue quests are turned in, not accepted"
	if def.coming_soon:
		return "Awakens in a future update"
	var store: QuestProgressStore = get_store(def, account, character)
	if store == null:
		return "No character"
	if store.is_completed(def.id):
		return "Already completed"
	if store.is_active(def.id):
		return "Already active"
	if character == null or character.level < def.required_level:
		return "Requires Lv. %d" % def.required_level
	if def.prerequisite_quest_id != &"":
		var prerequisite: QuestDef = QuestCatalog.get_quest(def.prerequisite_quest_id)
		if prerequisite != null and not is_done(prerequisite, account, character):
			return "Finish \"%s\" first" % prerequisite.title
	for extra_id: StringName in def.extra_prerequisite_ids:
		var extra: QuestDef = QuestCatalog.get_quest(extra_id)
		if extra != null and not is_done(extra, account, character):
			return "Finish \"%s\" first" % extra.title
	return ""


## Blue turn-ins appear on the Bounty Board once their level and prerequisites are met.
static func is_blue_available(def: QuestDef, account: AccountData, character: CharacterData) -> bool:
	if def.quest_type != QuestDef.BLUE or character == null or character.level < def.required_level:
		return false
	var ids: Array[StringName] = def.extra_prerequisite_ids.duplicate()
	if def.prerequisite_quest_id != &"":
		ids.append(def.prerequisite_quest_id)
	for id: StringName in ids:
		var prerequisite: QuestDef = QuestCatalog.get_quest(id)
		if prerequisite != null and not is_done(prerequisite, account, character):
			return false
	return true


## Adds `amount` to every matching objective of `store`'s active quests (or sets it
## to the maximum when `as_max`). Returns true if anything changed.
static func apply_progress(defs: Array[QuestDef], store: QuestProgressStore, type: StringName, target_id: StringName, amount: int, as_max: bool) -> bool:
	var changed: bool = false
	for def: QuestDef in defs:
		if not store.is_active(def.id):
			continue
		for i: int in def.objectives.size():
			var objective: QuestObjectiveDef = def.objectives[i]
			if objective.objective_type != type:
				continue
			if objective.target_id != &"" and objective.target_id != target_id:
				continue
			var old_value: int = store.get_progress(def.id, i)
			var new_value: int = maxi(old_value, amount) if as_max else old_value + amount
			new_value = mini(new_value, objective.target_count)
			if new_value != old_value:
				store.set_progress(def.id, i, new_value)
				changed = true
	return changed


## Takes the quest's costs (Blue kills / items) from the account. Call only when
## is_complete() is true.
static func consume_costs(def: QuestDef, account: AccountData) -> void:
	for objective: QuestObjectiveDef in def.objectives:
		if def.quest_type == QuestDef.BLUE and objective.objective_type == QuestObjectiveDef.KILL:
			account.active_quest_log.spend_banked_kills(objective.target_id, objective.target_count)
		elif objective.objective_type == QuestObjectiveDef.TURN_IN_ITEM and objective.consume_on_turn_in:
			var cost: Dictionary[StringName, int] = {objective.target_id: objective.target_count}
			account.consume_materials(cost)


## Pays gold, items and (Yellow) character rewards. EXP and unlock flags are applied
## by AccountManager (it owns the player-facing signals).
static func grant_rewards(def: QuestDef, account: AccountData, character: CharacterData) -> Array[String]:
	var lines: Array[String] = []
	if def.reward_gold > 0:
		account.add_gold(def.reward_gold)
		lines.append("%d Gold" % def.reward_gold)
	if def.reward_exp > 0:
		lines.append("%d EXP" % def.reward_exp)
	if def.quest_type == QuestDef.TEAL and def.reward_skill_points > 0:
		account.legacy_skill_points += def.reward_skill_points
		lines.append("+%d Skill Point for EVERY character" % def.reward_skill_points)
	for item_id: StringName in def.reward_items:
		_give_stack(account, item_id, def.reward_items[item_id])
		lines.append("%s x%d" % [ItemCatalog.get_stack_name(item_id), def.reward_items[item_id]])
	if def.bonus_item_id != &"" and randf() < def.bonus_item_chance:
		_give_stack(account, def.bonus_item_id, 1)
		lines.append("%s x1 (bonus!)" % ItemCatalog.get_stack_name(def.bonus_item_id))
	if character != null:
		if def.reward_skill_points > 0 and def.quest_type != QuestDef.TEAL:
			character.bonus_skill_points += def.reward_skill_points
			lines.append("+%d Skill Point" % def.reward_skill_points)
		if def.reward_belt_slot and PotionBeltRules.grant_third_slot(character):
			lines.append("3rd Auto-Potion Belt slot")
	return lines


## "Rewards: 150 EXP, 80 Gold, ..." for the quest UI.
static func describe_rewards(def: QuestDef) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if def.reward_exp > 0:
		parts.append("%d EXP" % def.reward_exp)
	if def.reward_gold > 0:
		parts.append("%d Gold" % def.reward_gold)
	for item_id: StringName in def.reward_items:
		parts.append("%s x%d" % [ItemCatalog.get_stack_name(item_id), def.reward_items[item_id]])
	if def.quest_type == QuestDef.TEAL and def.reward_skill_points > 0:
		parts.append("+%d Skill Point for EVERY character" % def.reward_skill_points)
	elif def.reward_skill_points > 0:
		parts.append("+%d Skill Point" % def.reward_skill_points)
	if def.reward_belt_slot:
		parts.append("3rd Belt Slot")
	if def.bonus_item_id != &"":
		parts.append("%d%% chance of %s" % [roundi(def.bonus_item_chance * 100.0), ItemCatalog.get_stack_name(def.bonus_item_id)])
	return "Rewards: " + ", ".join(parts)


## Materials go straight to the Storage Bank, potions to the bag (storage if full).
static func _give_stack(account: AccountData, item_id: StringName, amount: int) -> void:
	if ItemCatalog.is_potion(item_id) and (PotionBeltRules.try_stock(item_id, amount) or account.bag.add_stack(item_id, amount)):
		return
	if not account.material_storage.add(item_id, amount):
		account.bank.add_stack(item_id, amount)


## Map access: the previous map must be cleared by THIS character.
static func get_map_lock_reason(character: CharacterData, map: MapDef) -> String:
	# Zone 0 is a one-time, account-wide tutorial: sealed for good once UNLOCK_ZONE_0_COMPLETE is set.
	if map.zone_id == MapDef.ZONE_0 and AccountManager.has_flag(UnlockFlags.ZONE_0_COMPLETE):
		return "The Trial Grounds are complete"
	if map.requires_visited_id != &"" and not character.visited_maps.has(map.requires_visited_id):
		var required: MapDef = MapCatalog.get_map(map.requires_visited_id)
		return "Visit %s first" % (required.display_name if required != null else "the previous town")
	# Zone 0 tutorial: each map opens only once the previous map's quest is turned in.
	if map.requires_quest_id != &"":
		var required_quest: QuestDef = QuestCatalog.get_quest(map.requires_quest_id)
		if required_quest != null and not is_done(required_quest, AccountManager.data, character):
			return "Finish \"%s\" first" % required_quest.title
	if map.gate_map_id == &"" or map.gate_kills <= 0:
		return ""
	var have: int = character.map_kill_counts.get(map.gate_map_id, 0)
	if have >= map.gate_kills:
		return ""
	var gate: MapDef = MapCatalog.get_map(map.gate_map_id)
	return "Defeat %d more monsters in %s (%d/%d)" % [map.gate_kills - have, gate.display_name if gate != null else "the previous map", have, map.gate_kills]
