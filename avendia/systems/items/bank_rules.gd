class_name BankRules
extends RefCounted
## Moves gear, stacks and gold between a character's own bag/gold and the Account Bank
## (reached through the Banker NPC). Every function returns "" on success or a reason.


static func deposit_item(account: AccountData, character: CharacterData, uuid: String) -> String:
	if account.bank.get_free_slots() <= 0:
		return "The bank is full"
	var item: ItemInstance = character.bag.remove_item(uuid)
	if item == null:
		return "Item not in your bag"
	account.bank.add_item(item)
	return ""


static func withdraw_item(account: AccountData, character: CharacterData, uuid: String) -> String:
	if character.bag.get_free_slots() <= 0:
		return "Your bag is full"
	var item: ItemInstance = account.bank.remove_item(uuid)
	if item == null:
		return "Item not in the bank"
	character.bag.add_item(item)
	return ""


static func deposit_stack(account: AccountData, character: CharacterData, stack_id: StringName, amount: int = -1) -> String:
	var have: int = character.bag.get_stack_count(stack_id)
	if have <= 0:
		return "None in your bag"
	if not account.bank.can_add_stack(stack_id):
		return "The bank is full"
	var moved: int = character.bag.remove_stack(stack_id, have if amount < 0 else mini(amount, have))
	account.bank.add_stack(stack_id, moved)
	return ""


static func withdraw_stack(account: AccountData, character: CharacterData, stack_id: StringName, amount: int = -1) -> String:
	var have: int = account.bank.get_stack_count(stack_id)
	if have <= 0:
		return "None in the bank"
	if not character.bag.can_add_stack(stack_id):
		return "Your bag is full"
	var moved: int = account.bank.remove_stack(stack_id, have if amount < 0 else mini(amount, have))
	character.bag.add_stack(stack_id, moved)
	return ""


## amount < 0 = everything the character has.
static func deposit_gold(account: AccountData, character: CharacterData, amount: int) -> String:
	var moved: int = character.gold if amount < 0 else amount
	if moved <= 0 or moved > character.gold:
		return "Not enough gold"
	character.gold -= moved
	account.bank_gold += moved
	account.changed.emit()
	return ""


static func withdraw_gold(account: AccountData, character: CharacterData, amount: int) -> String:
	var moved: int = account.bank_gold if amount < 0 else amount
	if moved <= 0 or moved > account.bank_gold:
		return "Not enough bank gold"
	account.bank_gold -= moved
	character.gold += moved
	account.changed.emit()
	return ""
