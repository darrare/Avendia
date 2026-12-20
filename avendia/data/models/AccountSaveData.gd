class_name AccountSaveData
extends RefCounted
## Root of save_data.json: the account economy (gold, Shared Bag, Material
## Storage, augments), the character roster (every CharacterData with its
## equipment, Auto-Potion Belt and spec loadouts) and small UI preferences.

## v4 (key map: docs/data_ids.md §4). The schema changed in place during the Zone 1 rebuild:
## from_dict falls back to defaults for missing keys, but dev saves from before should be wiped (F4 debug panel -> Wipe Save & New Game).
## Saves older than v4 are discarded on load.
const SAVE_VERSION: int = 4

var save_version: int = SAVE_VERSION
## Unix seconds (UTC) when written. Phase 4B uses it with last_verified_utc.
var saved_utc: int = 0
var account: AccountData = AccountData.new()
var roster: RosterData = RosterData.new()
## Player-chosen UI state, e.g. { "roster_bar_collapsed": false }.
var settings: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"save_version": save_version,
		"saved_utc": saved_utc,
		"account": account.to_dict(),
		"roster": roster.to_dict(),
		"settings": settings.duplicate(true),
	}


static func from_dict(data: Dictionary) -> AccountSaveData:
	var save: AccountSaveData = AccountSaveData.new()
	save.save_version = SerializationUtil.get_int(data, "save_version", 0)
	save.saved_utc = SerializationUtil.get_int(data, "saved_utc", 0)
	save.account = AccountData.from_dict(SerializationUtil.get_dict(data, "account"))
	save.roster = RosterData.from_dict(SerializationUtil.get_dict(data, "roster"))
	save.settings = SerializationUtil.get_dict(data, "settings").duplicate(true)
	return save
