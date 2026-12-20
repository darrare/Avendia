class_name CauldronBay
extends RefCounted
## One Brewing Cauldron queue slot: a recipe being brewed `queued` more times,
## with the finished output waiting to be collected.

var recipe_id: StringName = &""
## Brews still to finish (the one in progress included).
var queued: int = 0
## Seconds into the brew in progress.
var progress: float = 0.0
## Finished output units waiting for Collect (recipe output_id x count).
var ready: int = 0


func is_idle() -> bool:
	return queued <= 0 and ready <= 0


func to_dict() -> Dictionary:
	return {
		"recipe_id": String(recipe_id),
		"queued": queued,
		"progress": progress,
		"ready": ready,
	}


static func from_dict(data: Dictionary) -> CauldronBay:
	var bay: CauldronBay = CauldronBay.new()
	bay.recipe_id = StringName(SerializationUtil.get_string(data, "recipe_id", ""))
	bay.queued = maxi(0, SerializationUtil.get_int(data, "queued", 0))
	bay.progress = maxf(0.0, SerializationUtil.get_float(data, "progress", 0.0))
	bay.ready = maxi(0, SerializationUtil.get_int(data, "ready", 0))
	return bay
