class_name PotionBeltSlot
extends RefCounted
## One Auto-Potion Belt slot: a potion stack plus the active dose's timer.
## When the active dose expires, the next potion in the stack is consumed
## automatically (online play, Auto Mode, or GameClock offline chunks).
## Rank I and Rank II of one family share a slot: `potion_id` / `count` is the lead rank and
## `reserve` holds the other ranks of that family, promoted (lowest rank first) when the lead
## runs out. Same-family ranks share a duration (ASSUMPTION, true for every Zone 1 potion).

var potion_id: StringName = &""
var count: int = 0
## Other ranks waiting behind the lead: { &"pot_might_2": 3 }.
var reserve: Dictionary[StringName, int] = {}
## Seconds left on the active dose (0 = no dose running).
var remaining: float = 0.0


func is_empty() -> bool:
	return potion_id == &"" or (get_total_count() <= 0 and remaining <= 0.0)


## Unopened potions of every rank in this slot.
func get_total_count() -> int:
	var total: int = count
	for amount: int in reserve.values():
		total += amount
	return total


## Unopened potions per id (lead rank plus reserve).
func get_counts() -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	if potion_id != &"" and count > 0:
		counts[potion_id] = count
	for reserve_id: StringName in reserve:
		counts[reserve_id] = counts.get(reserve_id, 0) + reserve[reserve_id]
	return counts


## Adds `amount` of `new_id` (same family as the lead). Ranks other than the lead wait in reserve.
func add_potions(new_id: StringName, amount: int) -> void:
	if amount <= 0:
		return
	if potion_id == &"" or new_id == potion_id:
		potion_id = new_id
		count += amount
	elif count <= 0 and remaining <= 0.0:
		potion_id = new_id
		count = amount
	else:
		reserve[new_id] = reserve.get(new_id, 0) + amount


func copy_from(source: PotionBeltSlot) -> void:
	potion_id = source.potion_id
	count = source.count
	remaining = source.remaining
	reserve = source.reserve.duplicate()


## Makes the lowest-rank reserve potion the lead once the lead is used up. False if none waits.
func _promote_reserve() -> bool:
	var ids: Array[StringName] = []
	ids.assign(reserve.keys())
	ids.sort()
	for reserve_id: StringName in ids:
		if reserve[reserve_id] > 0:
			potion_id = reserve_id
			count = reserve[reserve_id]
			reserve.erase(reserve_id)
			return true
	return false


func is_active() -> bool:
	return potion_id != &"" and remaining > 0.0


func clear() -> void:
	potion_id = &""
	count = 0
	remaining = 0.0
	reserve = {}


## Advances the timer by `seconds`, consuming the next dose whenever the active
## one runs out. Returns true if doses started/ended (stat bonuses may change).
func advance(seconds: float, duration: float) -> bool:
	if potion_id == &"" or duration <= 0.0:
		return false
	var changed: bool = false
	var left: float = seconds
	while true:
		if remaining <= 0.0:
			if count <= 0:
				if _promote_reserve():
					changed = true
					continue
				potion_id = &""
				return true
			count -= 1
			remaining = duration
			changed = true
		if left <= 0.0:
			break
		var step: float = minf(left, remaining)
		remaining -= step
		left -= step
	return changed


func to_dict() -> Dictionary:
	return {"potion_id": String(potion_id), "count": count, "remaining": remaining, "reserve": SerializationUtil.count_map_to_dict(reserve)}


static func from_dict(data: Dictionary) -> PotionBeltSlot:
	var slot: PotionBeltSlot = PotionBeltSlot.new()
	slot.potion_id = StringName(SerializationUtil.get_string(data, "potion_id", ""))
	slot.count = maxi(0, SerializationUtil.get_int(data, "count", 0))
	slot.remaining = maxf(0.0, SerializationUtil.get_float(data, "remaining", 0.0))
	slot.reserve = SerializationUtil.get_count_map(data, "reserve")
	if slot.get_total_count() <= 0 and slot.remaining <= 0.0:
		slot.clear()
	return slot
