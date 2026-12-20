class_name RosterData
extends RefCounted
## The account's characters (IdleOn-style roster). Every character shares the
## account economy (AccountData); this only holds who exists, which slot is
## active and how many slots are unlocked. Explicit to_dict()/from_dict().

signal changed

## Fresh accounts start with 1 slot unlocked; one more unlocks (account-wide) each time ANY
## character first reaches Lv. 10/20/.../70 (docs/GameplayFeatures/roster_and_idle.md).
const MAX_SLOTS: int = 8
const DEFAULT_SLOTS_UNLOCKED: int = 1
const SLOT_LEVEL_MILESTONES: Array[int] = [10, 20, 30, 40, 50, 60, 70]
const NAME_MIN: int = 2
const NAME_MAX: int = 16

var characters: Array[CharacterData] = []
## -1 = no character yet (fresh account).
var active_character_index: int = -1
var unlocked_slots: int = DEFAULT_SLOTS_UNLOCKED
## Monotonic counter for unique character ids (never reused after deletes).
var next_character_number: int = 1


## Slots earned by a character level: 1 starter + 1 per milestone reached.
static func slots_for_level(level: int) -> int:
	var slots: int = DEFAULT_SLOTS_UNLOCKED
	for milestone: int in SLOT_LEVEL_MILESTONES:
		if level >= milestone:
			slots += 1
	return mini(slots, MAX_SLOTS)


## Raises unlocked_slots to what the highest-level character has earned (never lowers it).
## Returns true if a new slot opened.
func sync_unlocked_slots() -> bool:
	var best: int = DEFAULT_SLOTS_UNLOCKED
	for character: CharacterData in characters:
		best = maxi(best, slots_for_level(character.level))
	if best <= unlocked_slots:
		return false
	unlocked_slots = best
	changed.emit()
	return true


func size() -> int:
	return characters.size()


func is_empty() -> bool:
	return characters.is_empty()


func get_active() -> CharacterData:
	return characters[active_character_index] if active_character_index >= 0 and active_character_index < characters.size() else null


func get_character(index: int) -> CharacterData:
	return characters[index] if index >= 0 and index < characters.size() else null


func find_index(character_id: String) -> int:
	for i: int in characters.size():
		if characters[i].character_id == character_id:
			return i
	return -1


## "" when a new character can be made, else the reason.
func can_create() -> String:
	if characters.size() >= unlocked_slots:
		return "All %d roster slots are in use" % unlocked_slots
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
	if active_character_index < 0:
		active_character_index = 0
	changed.emit()
	return character


func set_active(index: int) -> bool:
	if index < 0 or index >= characters.size() or index == active_character_index:
		return false
	active_character_index = index
	changed.emit()
	return true


## A deleted character's equipment, belt, bag contents and gold move to the Account Bank.
## Refused if the bank can't hold them, or if it is the only character.
func delete_character(index: int, account: AccountData) -> String:
	var character: CharacterData = get_character(index)
	if character == null:
		return "No character in that slot"
	if characters.size() <= 1:
		return "You need at least one character"
	var needed: int = character.equipment.size() + character.bag.gear.size()
	var new_stacks: Dictionary[StringName, bool] = {}
	for stack_id: StringName in character.bag.stacks:
		new_stacks[stack_id] = true
	for slot: PotionBeltSlot in character.potion_belt:
		for belt_id: StringName in slot.get_counts():
			new_stacks[belt_id] = true
	if character.heal_slot_id != &"" and character.heal_slot_count > 0:
		new_stacks[character.heal_slot_id] = true
	for stack_id: StringName in new_stacks:
		if account.bank.get_stack_count(stack_id) <= 0:
			needed += 1
	if account.bank.get_free_slots() < needed:
		return "Free %d bank slot%s first (a deleted character's items move to the Account Bank)" % [needed, "" if needed == 1 else "s"]
	for slot_id: StringName in character.equipment:
		account.bank.add_item(character.equipment[slot_id])
	for item: ItemInstance in character.bag.gear:
		account.bank.add_item(item)
	for stack_id: StringName in character.bag.stacks:
		account.bank.add_stack(stack_id, character.bag.stacks[stack_id])
	for slot: PotionBeltSlot in character.potion_belt:
		var belt_counts: Dictionary[StringName, int] = slot.get_counts()
		for belt_id: StringName in belt_counts:
			account.bank.add_stack(belt_id, belt_counts[belt_id])
	if character.heal_slot_id != &"" and character.heal_slot_count > 0:
		account.bank.add_stack(character.heal_slot_id, character.heal_slot_count)
	account.bank_gold += character.gold
	characters.remove_at(index)
	if active_character_index >= characters.size() or index < active_character_index:
		active_character_index = maxi(0, active_character_index - 1)
	changed.emit()
	return ""


func to_dict() -> Dictionary:
	var saved: Array[Dictionary] = []
	for character: CharacterData in characters:
		saved.append(character.to_dict())
	return {
		"characters": saved,
		"active_character_index": active_character_index,
		"unlocked_slots": unlocked_slots,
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
	roster.unlocked_slots = clampi(SerializationUtil.get_int(data, "unlocked_slots", DEFAULT_SLOTS_UNLOCKED), DEFAULT_SLOTS_UNLOCKED, MAX_SLOTS)
	roster.unlocked_slots = maxi(roster.unlocked_slots, roster.characters.size())
	roster.sync_unlocked_slots()
	roster.next_character_number = maxi(SerializationUtil.get_int(data, "next_character_number", 1), roster.characters.size() + 1)
	roster.active_character_index = -1 if roster.characters.is_empty() else clampi(SerializationUtil.get_int(data, "active_character_index", 0), 0, roster.characters.size() - 1)
	return roster
