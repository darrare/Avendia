class_name CauldronData
extends RefCounted
## Account-wide Greenhollow Brewing Cauldrons: the upgrade tier (1..4), purchased
## extra bays (Bay 1 comes from the Orange quest flag) and the three queues.

const BAY_COUNT: int = 3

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
		"tier": tier,
		"extra_bays": extra_bays,
		"bays": saved,
		"last_tick_utc": last_tick_utc,
	}


static func from_dict(data: Dictionary) -> CauldronData:
	var cauldron: CauldronData = CauldronData.new()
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
