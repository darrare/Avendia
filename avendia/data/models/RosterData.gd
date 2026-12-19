class_name RosterData
extends RefCounted
## The account's characters (IdleOn-style roster). Every character shares the
## account economy (AccountData); this only holds who exists, which slot is
## active and how many slots are unlocked. Explicit to_dict()/from_dict().

signal changed

## Fresh accounts start with 1 slot unlocked; every additional slot is unlocked
## through progression/quests (e.g. quest_z1_o5 unlocks slot 2).
const MAX_SLOTS: int = 4
const DEFAULT_SLOTS_UNLOCKED: int = 1
const NAME_MIN: int = 2
const NAME_MAX: int = 16

var characters: Array[CharacterData] = []
## -1 = no character yet (fresh account).
var active_index: int = -1
var slots_unlocked: int = DEFAULT_SLOTS_UNLOCKED
## Monotonic counter for unique character ids (never reused after deletes).
var next_character_number: int = 1


func size() -> int:
	return characters.size()


func is_empty() -> bool:
	return characters.is_empty()


func get_active() -> CharacterData:
	return characters[active_index] if active_index >= 0 and active_index < characters.size() else null


func get_character(index: int) -> CharacterData:
	return characters[index] if index >= 0 and index < characters.size() else null


func find_index(character_id: String) -> int:
	for i: int in characters.size():
		if characters[i].character_id == character_id:
			return i
	return -1


## "" when a new character can be made, else the reason.
func can_create() -> String:
	if characters.size() >= slots_unlocked:
		return "All %d roster slots are in use" % slots_unlocked
	return ""


## "" when valid, else the reason. Names are trimmed, 2-16 letters/digits/spaces,
## unique per account (case-insensitive).
func validate_name(raw_name: String) -> String:
	var clean: String = raw_name.strip_edges()
	if clean.length() < NAME_MIN or clean.length() > NAME_MAX:
		return "Name must be %d-%d characters" % [NAME_MIN, NAME_MAX]
	var regex: RegEx = RegEx.create_from_string("^[A-Za-z0-9 ]+$")
	if regex.search(clean) == null:
		return "Letters, numbers and spaces only"
	for character: CharacterData in characters:
		if character.display_name.to_lower() == clean.to_lower():
			return "Another character already uses that name"
	return ""


## Creates a level 1 character in the next free slot. Returns null if invalid.
func create_character(class_id: StringName, raw_name: String) -> CharacterData:
	if can_create() != "" or validate_name(raw_name) != "" or not ClassCatalog.is_playable(class_id):
		return null
	var class_def: ClassJobDef = ClassCatalog.get_class_def(class_id)
	var character: CharacterData = CharacterData.create_new("char_%03d" % next_character_number, raw_name.strip_edges(), class_def)
	next_character_number += 1
	characters.append(character)
	if active_index < 0:
		active_index = 0
	changed.emit()
	return character


func set_active(index: int) -> bool:
	if index < 0 or index >= characters.size() or index == active_index:
		return false
	active_index = index
	changed.emit()
	return true


## Gear and potions are account-bound: a deleted character's equipment and belt
## stacks return to the Shared Bag. Refused if the bag can't hold them, or if it
## is the only character.
func delete_character(index: int, account: AccountData) -> String:
	var character: CharacterData = get_character(index)
	if character == null:
		return "No character in that slot"
	if characters.size() <= 1:
		return "You need at least one character"
	var needed: int = character.equipment.size()
	for slot: PotionBeltSlot in character.potion_belt:
		if slot.potion_id != &"" and slot.count > 0 and account.bag.get_stack_count(slot.potion_id) <= 0:
			needed += 1
	if account.bag.get_free_slots() < needed:
		return "Free %d bag slot%s first (equipped gear returns to the Shared Bag)" % [needed, "" if needed == 1 else "s"]
	for slot_id: StringName in character.equipment:
		account.bag.add_item(character.equipment[slot_id])
	for slot: PotionBeltSlot in character.potion_belt:
		if slot.potion_id != &"" and slot.count > 0:
			account.bag.add_stack(slot.potion_id, slot.count)
	characters.remove_at(index)
	if active_index >= characters.size() or index < active_index:
		active_index = maxi(0, active_index - 1)
	changed.emit()
	return ""


func to_dict() -> Dictionary:
	var saved: Array[Dictionary] = []
	for character: CharacterData in characters:
		saved.append(character.to_dict())
	return {
		"characters": saved,
		"active_index": active_index,
		"slots_unlocked": slots_unlocked,
		"next_character_number": next_character_number,
	}


static func from_dict(data: Dictionary) -> RosterData:
	var roster: RosterData = RosterData.new()
	for entry: Variant in SerializationUtil.get_array(data, "characters"):
		if entry is Dictionary and roster.characters.size() < MAX_SLOTS:
			var entry_dict: Dictionary = entry
			var character: CharacterData = CharacterData.from_dict(entry_dict)
			if ClassCatalog.is_playable(character.class_id):
				roster.characters.append(character)
	roster.slots_unlocked = clampi(SerializationUtil.get_int(data, "slots_unlocked", DEFAULT_SLOTS_UNLOCKED), DEFAULT_SLOTS_UNLOCKED, MAX_SLOTS)
	roster.slots_unlocked = maxi(roster.slots_unlocked, roster.characters.size())
	roster.next_character_number = maxi(SerializationUtil.get_int(data, "next_character_number", 1), roster.characters.size() + 1)
	roster.active_index = -1 if roster.characters.is_empty() else clampi(SerializationUtil.get_int(data, "active_index", 0), 0, roster.characters.size() - 1)
	return roster
