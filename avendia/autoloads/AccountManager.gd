extends Node
## Account singleton: owns everything account-bound. AccountData (gold, Shared
## Bag, Material Storage, Boss Crafting Augments) and the RosterData (every
## character with its equipment, Auto-Potion Belt and spec loadouts). Scenes
## react to active_character_changed and never keep their own roster.
## SaveManager persists it through build_save() / apply_save().

signal account_changed
## Character created, deleted or slots unlocked (roster UI).
signal roster_changed
## The controlled character changed (quick-swap, creation or load).
signal active_character_changed(character: CharacterData)
## A ground drop was picked up (HUD loot feed).
signal loot_collected(label: String, color: Color)
## A pickup or action could not complete (e.g. "Bag is full").
signal loot_blocked(reason: String)

var data: AccountData = AccountData.new()
var roster: RosterData = RosterData.new()
## UI preferences persisted with the save (see AccountSaveData.settings).
var settings: Dictionary = {}


func _ready() -> void:
	_connect_models()


# --- Roster -------------------------------------------------------------------------

func get_active_character() -> CharacterData:
	return roster.get_active()


## Creates a character; the very first one becomes active immediately.
func create_character(class_id: StringName, raw_name: String) -> CharacterData:
	var had_active: bool = roster.get_active() != null
	var character: CharacterData = roster.create_character(class_id, raw_name)
	if character != null:
		roster_changed.emit()
		if not had_active:
			active_character_changed.emit(character)
	return character


## 1-click quick-swap. Returns false if the slot is empty or already active.
func switch_to(index: int) -> bool:
	if not roster.set_active(index):
		return false
	active_character_changed.emit(roster.get_active())
	return true


func switch_to_next() -> bool:
	if roster.size() < 2:
		return false
	return switch_to((roster.active_index + 1) % roster.size())


func delete_character(index: int) -> String:
	var was_active: bool = index == roster.active_index
	var previous: CharacterData = roster.get_active()
	var reason: String = roster.delete_character(index, data)
	if reason == "":
		roster_changed.emit()
		if was_active or roster.get_active() != previous:
			active_character_changed.emit(roster.get_active())
	return reason


# --- Save / load ------------------------------------------------------------------

func build_save() -> AccountSaveData:
	var save: AccountSaveData = AccountSaveData.new()
	save.saved_utc = int(Time.get_unix_time_from_system())
	save.account = data
	save.roster = roster
	save.settings = settings.duplicate(true)
	return save


func apply_save(save: AccountSaveData) -> void:
	_disconnect_models()
	data = save.account
	roster = save.roster
	settings = save.settings.duplicate(true)
	_connect_models()
	account_changed.emit()
	roster_changed.emit()
	active_character_changed.emit(roster.get_active())


## Fresh account: no characters, empty economy.
func reset() -> void:
	apply_save(AccountSaveData.new())


func get_setting(key: String, default_value: Variant) -> Variant:
	return settings.get(key, default_value)


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value


# --- Notifications ------------------------------------------------------------------

func notify_loot_collected(label: String, color: Color) -> void:
	loot_collected.emit(label, color)


func notify_blocked(reason: String) -> void:
	loot_blocked.emit(reason)


func _connect_models() -> void:
	if not data.changed.is_connected(account_changed.emit):
		data.changed.connect(account_changed.emit)


func _disconnect_models() -> void:
	if data.changed.is_connected(account_changed.emit):
		data.changed.disconnect(account_changed.emit)
