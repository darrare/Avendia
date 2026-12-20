class_name PotionBeltRules
extends RefCounted
## Auto-Potion Belt management: whole potion stacks move between the Shared Bag
## and a character's belt slots. Returns "" on success or a reason.

const THIRD_SLOT_GOLD: int = 2500


## Assigns the bag's whole stack of `potion_id`. If another slot already holds
## that potion the stack merges there (no doubled buffs); a different potion
## already in the target slot returns to the bag.
static func assign(account: AccountData, character: CharacterData, potion_id: StringName, belt_index: int) -> String:
	if ItemCatalog.get_potion(potion_id) == null:
		return "Not a potion"
	var amount: int = account.bag.get_stack_count(potion_id)
	if amount <= 0:
		return "No potions of that kind in the bag"
	for i: int in character.belt_slots_unlocked:
		if character.potion_belt[i].potion_id == potion_id:
			character.potion_belt[i].count += account.bag.remove_stack(potion_id, amount)
			return ""
	if belt_index < 0 or belt_index >= character.belt_slots_unlocked:
		return "Belt slot locked"
	var slot: PotionBeltSlot = character.potion_belt[belt_index]
	if slot.potion_id != &"" and slot.count > 0:
		account.bag.add_stack(slot.potion_id, slot.count)
	slot.potion_id = potion_id
	slot.count = account.bag.remove_stack(potion_id, amount)
	slot.remaining = 0.0
	return ""


## Loot / rewards / purchases of a potion the active character already wears on the belt
## go straight into that slot. Returns true when the whole amount was absorbed.
static func try_stock(potion_id: StringName, amount: int) -> bool:
	var character: CharacterData = AccountManager.get_active_character()
	if character == null or amount <= 0 or not ItemCatalog.is_potion(potion_id):
		return false
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		if character.potion_belt[i].potion_id == potion_id:
			character.potion_belt[i].count += amount
			AccountManager.data.changed.emit()
			return true
	return false


## True when `try_stock` would take the potion (so a full bag does not block pickup).
static func can_stock(potion_id: StringName) -> bool:
	var character: CharacterData = AccountManager.get_active_character()
	if character == null or not ItemCatalog.is_potion(potion_id):
		return false
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		if character.potion_belt[i].potion_id == potion_id:
			return true
	return false


## Returns the unopened potions to the bag; the active dose ends.
static func remove(account: AccountData, character: CharacterData, belt_index: int) -> String:
	if belt_index < 0 or belt_index >= character.potion_belt.size():
		return "Invalid slot"
	var slot: PotionBeltSlot = character.potion_belt[belt_index]
	if slot.potion_id == &"":
		return "Slot is empty"
	if slot.count > 0 and not account.bag.add_stack(slot.potion_id, slot.count):
		return "Bag is full"
	slot.clear()
	return ""


static func unlock_third_slot(account: AccountData, character: CharacterData) -> String:
	if character.belt_slots_unlocked >= CharacterData.BELT_SLOTS_MAX:
		return "Already unlocked"
	if not account.spend_gold(THIRD_SLOT_GOLD):
		return "Needs %d gold" % THIRD_SLOT_GOLD
	character.belt_slots_unlocked = CharacterData.BELT_SLOTS_MAX
	return ""
