class_name OverkillRules
extends RefCounted
## Multi-Kill (docs/CONTENT_ZONE1.md §4): a character whose power rating (effective
## damage per second, DerivedStats.power_rating) is at least 2x a regular monster's
## Max HP credits floor(rating / max HP) kills per defeat (capped at 5 in Zone 1),
## multiplying EXP, gold and monster-material drops. It works silently in the
## background, and rates fast low-damage and slow heavy classes equally.

const THRESHOLD: float = 2.0
const KILL_CAP: int = 5


## Kills credited by one defeat (always at least 1).
static func get_kill_count(power_rating: float, max_hp: int) -> int:
	if max_hp <= 0 or power_rating < THRESHOLD * float(max_hp):
		return 1
	return clampi(floori(power_rating / float(max_hp)), 1, KILL_CAP)
