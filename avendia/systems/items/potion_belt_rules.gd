class_name PotionBeltRules
extends RefCounted
## Auto-Potion Belt management (docs/GameplayFeatures/bank_and_potions.md): whole potion stacks
## move between the character's bag and the belt. Buff potions go to the 2-3 belt slots (Rank I
## and Rank II of one family share a slot); Healing Draughts go to the dedicated HEAL slot
## (`CharacterData.heal_slot_id` / `heal_slot_count`). Returns "" on success or a reason.

## Alchemy Mastery level at which the belt refills straight from the Account Bank.
const BANK_PULL_ALCHEMY_LEVEL: int = 11
## Quest that unlocks the 3rd belt slot (granted by QuestRules through `reward_belt_slot`).
const THIRD_SLOT_QUEST_ID: StringName = &"quest_z1_y2"


## Assigns the bag's whole stack of `potion_id`. Healing Draughts fill the HEAL slot; buffs merge
## into the slot already holding their family (Rank I + II stack); otherwise they take
## `belt_index`, returning whatever other family sat there to the bag.
static func assign(account: AccountData, character: CharacterData, potion_id: StringName, belt_index: int) -> String:
	var potion: PotionDef = ItemCatalog.get_potion(potion_id)
	if potion == null:
		return "Not a potion"
	var amount: int = account.bag.get_stack_count(potion_id)
	if amount <= 0:
		return "No potions of that kind in the bag"
	if potion.kind == PotionDef.KIND_HEAL:
		return _assign_heal(account, character, potion_id, amount)
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		if _slot_family(character.potion_belt[i]) == potion.family and potion.family != &"":
			character.potion_belt[i].add_potions(potion_id, account.bag.remove_stack(potion_id, amount))
			account.changed.emit()
			return ""
	if belt_index < 0 or belt_index >= character.belt_slots_unlocked:
		return "Belt slot locked"
	var slot: PotionBeltSlot = character.potion_belt[belt_index]
	if not slot.is_empty():
		var returned: String = _return_to_bag(account, slot.get_counts())
		if returned != "":
			return returned
	slot.clear()
	slot.add_potions(potion_id, account.bag.remove_stack(potion_id, amount))
	account.changed.emit()
	return ""


static func _assign_heal(account: AccountData, character: CharacterData, potion_id: StringName, amount: int) -> String:
	if character.heal_slot_id != &"" and character.heal_slot_id != potion_id and character.heal_slot_count > 0:
		var returned: String = _return_to_bag(account, _single(character.heal_slot_id, character.heal_slot_count))
		if returned != "":
			return returned
		character.heal_slot_count = 0
	character.heal_slot_id = potion_id
	character.heal_slot_count += account.bag.remove_stack(potion_id, amount)
	account.changed.emit()
	return ""


static func _return_to_bag(account: AccountData, counts: Dictionary[StringName, int]) -> String:
	for stack_id: StringName in counts:
		if not account.bag.can_add_stack(stack_id, counts[stack_id]):
			return "Bag is full"
	for stack_id: StringName in counts:
		account.bag.add_stack(stack_id, counts[stack_id])
	return ""


static func _single(stack_id: StringName, amount: int) -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	counts[stack_id] = amount
	return counts


static func _slot_family(slot: PotionBeltSlot) -> StringName:
	var potion: PotionDef = ItemCatalog.get_potion(slot.potion_id)
	return potion.family if potion != null else &""


## Loot / rewards / purchases of a potion the active character already wears (HEAL slot or a belt
## slot of the same family) go straight into that slot. Returns true when the whole amount was absorbed.
static func try_stock(potion_id: StringName, amount: int) -> bool:
	var character: CharacterData = AccountManager.get_active_character()
	if amount <= 0 or not can_stock(potion_id):
		return false
	if _stock_target(character, potion_id) == -2:
		character.heal_slot_count += amount
	else:
		character.potion_belt[_stock_target(character, potion_id)].add_potions(potion_id, amount)
	AccountManager.data.changed.emit()
	return true


## True when `try_stock` would take the potion (so a full bag does not block pickup).
static func can_stock(potion_id: StringName) -> bool:
	var character: CharacterData = AccountManager.get_active_character()
	if character == null or not ItemCatalog.is_potion(potion_id):
		return false
	return _stock_target(character, potion_id) != -1


## -2 = the HEAL slot, 0.. = a belt slot index, -1 = nowhere.
static func _stock_target(character: CharacterData, potion_id: StringName) -> int:
	var potion: PotionDef = ItemCatalog.get_potion(potion_id)
	if potion == null:
		return -1
	if potion.kind == PotionDef.KIND_HEAL:
		return -2 if character.heal_slot_id == potion_id else -1
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		if potion.family != &"" and _slot_family(character.potion_belt[i]) == potion.family:
			return i
	return -1


## Returns the unopened potions to the bag; the active dose ends.
static func remove(account: AccountData, character: CharacterData, belt_index: int) -> String:
	if belt_index < 0 or belt_index >= character.potion_belt.size():
		return "Invalid slot"
	var slot: PotionBeltSlot = character.potion_belt[belt_index]
	if slot.potion_id == &"":
		return "Slot is empty"
	var returned: String = _return_to_bag(account, slot.get_counts())
	if returned != "":
		return returned
	slot.clear()
	account.changed.emit()
	return ""


static func remove_heal(account: AccountData, character: CharacterData) -> String:
	if character.heal_slot_id == &"":
		return "Slot is empty"
	if character.heal_slot_count > 0:
		var returned: String = _return_to_bag(account, _single(character.heal_slot_id, character.heal_slot_count))
		if returned != "":
			return returned
	character.heal_slot_id = &""
	character.heal_slot_count = 0
	account.changed.emit()
	return ""


## The 3rd belt slot comes from the Yellow quest `quest_z1_y2` (QuestRules calls this); it is not for sale.
static func grant_third_slot(character: CharacterData) -> bool:
	if character.belt_slots_unlocked >= CharacterData.BELT_SLOTS_MAX:
		return false
	character.belt_slots_unlocked = CharacterData.BELT_SLOTS_MAX
	return true


## Alchemy Mastery Lv. 11+: a belt slot whose last dose is about to end pulls one more potion
## of its lead id from the Account Bank. Returns true when something was pulled.
static func pull_from_bank(account: AccountData, slot: PotionBeltSlot) -> bool:
	if account.cauldron.alchemy_level < BANK_PULL_ALCHEMY_LEVEL or slot.potion_id == &"" or slot.get_total_count() > 0:
		return false
	if account.bank.remove_stack(slot.potion_id, 1) <= 0:
		return false
	slot.count += 1
	return true
