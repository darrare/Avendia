class_name PotionBeltSlot
extends RefCounted
## One Auto-Potion Belt slot: a potion stack plus the active dose's timer.
## When the active dose expires, the next potion in the stack is consumed
## automatically (online play, Auto Mode, or GameClock offline chunks).

var potion_id: StringName = &""
var count: int = 0
## Seconds left on the active dose (0 = no dose running).
var remaining: float = 0.0


func is_empty() -> bool:
	return potion_id == &"" or (count <= 0 and remaining <= 0.0)


func is_active() -> bool:
	return potion_id != &"" and remaining > 0.0


func clear() -> void:
	potion_id = &""
	count = 0
	remaining = 0.0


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
	return {"potion_id": String(potion_id), "count": count, "remaining": remaining}


static func from_dict(data: Dictionary) -> PotionBeltSlot:
	var slot: PotionBeltSlot = PotionBeltSlot.new()
	slot.potion_id = StringName(SerializationUtil.get_string(data, "potion_id", ""))
	slot.count = maxi(0, SerializationUtil.get_int(data, "count", 0))
	slot.remaining = maxf(0.0, SerializationUtil.get_float(data, "remaining", 0.0))
	if slot.count <= 0 and slot.remaining <= 0.0:
		slot.clear()
	return slot
