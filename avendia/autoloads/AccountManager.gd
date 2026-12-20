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
## Quest accepted/progress changed (Quest Log, tracker).
signal quests_changed
## An unlock flag was granted (HUD / skill slots / menus reveal themselves).
signal unlocks_changed
## A quest was turned in. `reward_lines` is a printable reward summary.
signal quest_completed(def: QuestDef, reward_lines: Array[String])

var data: AccountData = AccountData.new()
var roster: RosterData = RosterData.new()
## UI preferences persisted with the save (see AccountSaveData.settings).
var settings: Dictionary = {}


func _ready() -> void:
	_connect_models()
	active_character_changed.connect(func(_character: CharacterData) -> void: refresh_quests())


# --- Roster -------------------------------------------------------------------------

func get_active_character() -> CharacterData:
	return roster.get_active()


## Creates a character; the very first one becomes active immediately.
func create_character(class_id: StringName, raw_name: String) -> CharacterData:
	var had_active: bool = roster.get_active() != null
	var character: CharacterData = roster.create_character(class_id, raw_name)
	if character != null:
		character.account_skill_points = data.legacy_skill_points
		character.map_id = MapCatalog.get_start_map_id(data.has_flag(UnlockFlags.ZONE_0_COMPLETE))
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
	return switch_to((roster.active_character_index + 1) % roster.size())


func delete_character(index: int) -> String:
	var was_active: bool = index == roster.active_character_index
	var previous: CharacterData = roster.get_active()
	var reason: String = roster.delete_character(index, data)
	if reason == "":
		roster_changed.emit()
		if was_active or roster.get_active() != previous:
			active_character_changed.emit(roster.get_active())
	return reason


# --- Quests & unlocks (Phase 5A) ------------------------------------------------------

func has_flag(flag: StringName) -> bool:
	return data.has_flag(flag)


## A hotbar slot is usable once the active character's loadout has a skill equipped in it
## (slot 0 = the free Basic skill). Slots 1..4 start empty and fill from unlocked ACTIVE_SKILL
## nodes (SpecLoadout.equipped_skills).
func is_skill_slot_unlocked(slot: int) -> bool:
	if slot <= 0:
		return true
	var character: CharacterData = roster.get_active()
	if character == null:
		return false
	var class_def: ClassJobDef = ClassCatalog.get_class_def(character.class_id)
	if class_def == null:
		return false
	var loadout: SpecLoadout = character.get_active_loadout()
	var skill_id: StringName = loadout.get_equipped(slot)
	return class_def.find_skill(skill_id) != null and SkillTreeRules.is_skill_unlocked(class_def, loadout, skill_id)


## Opens roster slots earned by the highest-level character (Lv. 10/20/.../70).
func refresh_roster_slots() -> void:
	if roster.sync_unlocked_slots():
		roster_changed.emit()
		unlocks_changed.emit()


## Roster Slot 2+ is open once the roster has more than the single default slot.
func is_roster_unlocked() -> bool:
	return roster.unlocked_slots >= 2


## Single entry point for gameplay events (kills, gathers, brews, crafts...). Updates
## the account-wide (Orange/Teal) quests, the active character's Yellow quests and the
## Blue kill banks.
func report_progress(type: StringName, target_id: StringName, amount: int = 1, as_max: bool = false) -> void:
	if amount <= 0:
		return
	var changed: bool = false
	if type == QuestObjectiveDef.KILL:
		var banking: CharacterData = roster.get_active()
		if banking != null:
			banking.quest_log.bank_kills(target_id, amount)
		changed = true
	var account_quests: Array[QuestDef] = []
	account_quests.append_array(QuestCatalog.get_by_type(QuestDef.ORANGE))
	account_quests.append_array(QuestCatalog.get_by_type(QuestDef.TEAL))
	changed = QuestRules.apply_progress(account_quests, data.quest_store, type, target_id, amount, as_max) or changed
	var character: CharacterData = roster.get_active()
	if character != null:
		changed = QuestRules.apply_progress(QuestCatalog.get_by_type(QuestDef.YELLOW), character.quest_log.yellow, type, target_id, amount, as_max) or changed
	if changed:
		refresh_quests()


## Finishes quests that complete themselves and tells the UI progress changed. Quests are
## accepted at their giver (or automatically on a map) and handed in there, not here.
func refresh_quests() -> void:
	var character: CharacterData = roster.get_active()
	if character != null:
		for def: QuestDef in QuestCatalog.get_all():
			if def.completes_itself() and QuestRules.is_active(def, data, character) and QuestRules.is_complete(def, data, character):
				_finish_quest(def, character)
	quests_changed.emit()


## The player entered `map_id`: remember the visit and auto-accept tutorial quests.
func on_map_entered(map_id: StringName) -> void:
	var character: CharacterData = roster.get_active()
	if character == null:
		return
	if not character.visited_maps.has(map_id):
		character.visited_maps.append(map_id)
	for def: QuestDef in QuestCatalog.get_all():
		if def.discover_map_id != map_id or QuestRules.can_accept(def, data, character) != "":
			continue
		if def.auto_accept:
			_accept(def)
		else:
			var store: QuestProgressStore = QuestRules.get_discovery_store(def, data, character)
			if store != null:
				store.discover(def.id)
	quests_changed.emit()


## Opening a giver's dialog shows (and records) everything it offers.
func discover_offers(giver_id: StringName) -> void:
	var character: CharacterData = roster.get_active()
	if character == null:
		return
	var changed: bool = false
	var defs: Array[QuestDef] = QuestGiverRules.get_offers(giver_id, data, character)
	for def: QuestDef in QuestCatalog.get_by_giver(giver_id):
		if def.giver_id == giver_id and QuestRules.is_blue_available(def, data, character) and not defs.has(def):
			defs.append(def)
	for def: QuestDef in defs:
		var store: QuestProgressStore = QuestRules.get_discovery_store(def, data, character)
		if store != null and store.discover(def.id):
			changed = true
	if changed:
		quests_changed.emit()


## Accepts a quest from its giver. Returns "" or a reason.
func accept_quest(quest_id: StringName) -> String:
	var def: QuestDef = QuestCatalog.get_quest(quest_id)
	var character: CharacterData = roster.get_active()
	if def == null:
		return "Unknown quest"
	var reason: String = QuestRules.can_accept(def, data, character)
	if reason == "":
		_accept(def)
		quests_changed.emit()
	return reason


## Turns in a finished quest (Blue quests can be turned in again and again).
func turn_in_quest(quest_id: StringName) -> String:
	var def: QuestDef = QuestCatalog.get_quest(quest_id)
	var character: CharacterData = roster.get_active()
	if def == null or character == null:
		return "Unknown quest"
	if def.coming_soon:
		return "Not available yet"
	if def.quest_type != QuestDef.BLUE and not QuestRules.is_active(def, data, character):
		return "Quest not active"
	if not QuestRules.is_complete(def, data, character):
		return "Objectives not complete"
	_finish_quest(def, character)
	quests_changed.emit()
	return ""


func _accept(def: QuestDef) -> void:
	var character: CharacterData = roster.get_active()
	var store: QuestProgressStore = QuestRules.get_store(def, data, character)
	if store == null:
		return
	store.accept(def.id)
	store.discover(def.id)
	data.active_quest_log.set_pinned(def.id, true) # shows in the tracker while there is room
	_grant_flags(def.accept_unlock_flags)


func _finish_quest(def: QuestDef, character: CharacterData) -> void:
	QuestRules.consume_costs(def, data)
	var lines: Array[String] = QuestRules.grant_rewards(def, data, character)
	var store: QuestProgressStore = QuestRules.get_store(def, data, character)
	if store != null:
		store.finish(def.id, def.objectives.size())
	if def.quest_type == QuestDef.TEAL:
		sync_legacy_skill_points()
	data.active_quest_log.set_pinned(def.id, false)
	_grant_flags(def.reward_unlock_flags)
	quest_completed.emit(def, lines)


## Every character (current and future) gets the account's Teal skill points.
func sync_legacy_skill_points() -> void:
	for character: CharacterData in roster.characters:
		character.account_skill_points = data.legacy_skill_points


func _grant_flags(flags: Array[StringName]) -> void:
	var granted: bool = false
	for flag: StringName in flags:
		if data.grant_flag(flag):
			granted = true
	if granted:
		unlocks_changed.emit()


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
	sync_legacy_skill_points()
	_connect_models()
	account_changed.emit()
	roster_changed.emit()
	active_character_changed.emit(roster.get_active())
	unlocks_changed.emit()
	refresh_quests()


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
	data.active_provider = roster.get_active
	if not data.changed.is_connected(account_changed.emit):
		data.changed.connect(account_changed.emit)


func _disconnect_models() -> void:
	if data.changed.is_connected(account_changed.emit):
		data.changed.disconnect(account_changed.emit)
