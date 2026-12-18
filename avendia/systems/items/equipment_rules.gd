class_name EquipmentRules
extends RefCounted
## Equip / unequip between the Shared Account Bag and a character's paper doll.
## Every function returns "" on success or a player-facing reason.


static func can_equip(character: CharacterData, item: ItemInstance, slot: StringName) -> String:
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def == null:
		return "Unknown item"
	if not EquipmentSlots.fits(slot, def.slot_type):
		return "Doesn't fit the %s slot" % EquipmentSlots.get_display_name(slot)
	if def.required_archetype != &"" and def.required_archetype != character.class_id:
		var class_def: ClassJobDef = ClassCatalog.get_class_def(def.required_archetype)
		return "%s only" % (class_def.display_name if class_def != null else String(def.required_archetype))
	return ""


## Default target slot: the item's slot, or the first empty ring slot for rings.
static func get_default_slot(character: CharacterData, item: ItemInstance) -> StringName:
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def == null:
		return &""
	var slots: Array[StringName] = EquipmentSlots.get_slots_for(def.slot_type)
	for slot: StringName in slots:
		if character.get_equipped(slot) == null:
			return slot
	return slots[0] if not slots.is_empty() else &""


## Moves a bag item onto the character; a previously equipped item swaps into the bag.
static func equip(account: AccountData, character: CharacterData, uuid: String, slot: StringName = &"") -> String:
	var item: ItemInstance = account.bag.find_item(uuid)
	if item == null:
		return "Item is not in the bag"
	var target: StringName = slot if slot != &"" else get_default_slot(character, item)
	var reason: String = can_equip(character, item, target)
	if reason != "":
		return reason
	account.bag.remove_item(uuid)
	var previous: ItemInstance = character.get_equipped(target)
	character.equipment[target] = item
	if previous != null:
		account.bag.add_item(previous)
	return ""


static func unequip(account: AccountData, character: CharacterData, slot: StringName) -> String:
	var item: ItemInstance = character.get_equipped(slot)
	if item == null:
		return "Slot is empty"
	if account.bag.get_free_slots() <= 0:
		return "Bag is full"
	character.equipment.erase(slot)
	account.bag.add_item(item)
	return ""


## Finds an item in the bag or on the character.
static func find_owned(account: AccountData, character: CharacterData, uuid: String) -> ItemInstance:
	var item: ItemInstance = account.bag.find_item(uuid)
	if item != null:
		return item
	for slot: StringName in character.equipment:
		if character.equipment[slot].uuid == uuid:
			return character.equipment[slot]
	return null
