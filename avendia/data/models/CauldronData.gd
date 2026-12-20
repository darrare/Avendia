class_name CauldronData
extends RefCounted
## Account-wide Greenhollow Brewing Cauldrons: the upgrade tier (1..4), purchased
## extra bays (Bay 1 comes from the Orange quest flag) and the three queues.

const BAY_COUNT: int = 3

## Phase 6 persisted shape (cauldron.md): station unlock, Alchemy Mastery, upgrade tracks,
## saved presets and the offline Catch-Up Banner. `tier`/`extra_bays`/`bays` below are the
## transitional Phase 5A queues until the Phase 6 rewrite (10 bays).
var unlocked: bool = false
var alchemy_level: int = 1
var alchemy_exp: float = 0.0
## Upgrade track id -> purchased rank (5 tracks).
var upgrades: Dictionary[StringName, int] = {}
## Saved bay arrays (3, or 4 at Alchemy Mastery Lv. 8+): each a list of recipe ids.
var presets: Array[Dictionary] = []
var last_checked_utc: int = 0
var catchup_summary: Dictionary = {}
var tier: int = 1
## Bays 2 and 3 bought with gold + monster drops (0..2).
var extra_bays: int = 0
var bays: Array[CauldronBay] = []
## Unix UTC of the last tick, so brewing continues while the game is closed.
var last_tick_utc: int = 0


func _init() -> void:
	while bays.size() < BAY_COUNT:
		bays.append(CauldronBay.new())


## Bay 1 needs the quest flag; bays 2 and 3 need the purchases.
func is_bay_open(index: int, bay_one_unlocked: bool) -> bool:
	if index == 0:
		return bay_one_unlocked
	return index <= extra_bays and bay_one_unlocked


func to_dict() -> Dictionary:
	var saved: Array[Dictionary] = []
	for bay: CauldronBay in bays:
		saved.append(bay.to_dict())
	return {
		"unlocked": unlocked,
		"alchemy_level": alchemy_level,
		"alchemy_exp": alchemy_exp,
		"upgrades": SerializationUtil.count_map_to_dict(upgrades),
		"presets": presets.duplicate(true),
		"last_checked_utc": last_checked_utc,
		"catchup_summary": catchup_summary.duplicate(true),
		"tier": tier,
		"extra_bays": extra_bays,
		"bays": saved,
		"last_tick_utc": last_tick_utc,
	}


static func from_dict(data: Dictionary) -> CauldronData:
	var cauldron: CauldronData = CauldronData.new()
	cauldron.unlocked = SerializationUtil.get_bool(data, "unlocked", false)
	cauldron.alchemy_level = maxi(1, SerializationUtil.get_int(data, "alchemy_level", 1))
	cauldron.alchemy_exp = maxf(0.0, SerializationUtil.get_float(data, "alchemy_exp", 0.0))
	cauldron.upgrades = SerializationUtil.get_count_map(data, "upgrades")
	for entry: Variant in SerializationUtil.get_array(data, "presets"):
		if entry is Dictionary:
			var preset: Dictionary = entry
			cauldron.presets.append(preset.duplicate(true))
	cauldron.last_checked_utc = maxi(0, SerializationUtil.get_int(data, "last_checked_utc", 0))
	cauldron.catchup_summary = SerializationUtil.get_dict(data, "catchup_summary").duplicate(true)
	cauldron.tier = clampi(SerializationUtil.get_int(data, "tier", 1), 1, 4)
	cauldron.extra_bays = clampi(SerializationUtil.get_int(data, "extra_bays", 0), 0, BAY_COUNT - 1)
	cauldron.last_tick_utc = maxi(0, SerializationUtil.get_int(data, "last_tick_utc", 0))
	var saved: Array = SerializationUtil.get_array(data, "bays")
	for i: int in mini(saved.size(), BAY_COUNT):
		var entry: Variant = saved[i]
		if entry is Dictionary:
			var entry_dict: Dictionary = entry
			cauldron.bays[i] = CauldronBay.from_dict(entry_dict)
	return cauldron
