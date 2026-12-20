class_name AnvilData
extends RefCounted
## Account-wide Anvil state (AccountData.anvil): Masterwork / Gem / Salvage station mastery.
## Rules arrive in Phase 6; this is the persisted shape (docs/GameplayFeatures/anvil.md).

var unlocked: bool = false
var anvil_level: int = 1
var anvil_exp: float = 0.0
## Upgrade track id -> purchased rank (6 tracks, see anvil.md).
var upgrades: Dictionary[StringName, int] = {}


## EXP needed to leave `level`: 100 x level^1.65 (anvil.md §D).
static func exp_to_next(level: int) -> float:
	return 100.0 * pow(float(maxi(level, 1)), 1.65)


## Adds Anvil Mastery EXP (Salvage, Field Auto-Salvage; Phase 6 adds Masterworking) and levels up.
func add_exp(amount: float) -> void:
	anvil_exp += maxf(amount, 0.0)
	while anvil_exp >= exp_to_next(anvil_level):
		anvil_exp -= exp_to_next(anvil_level)
		anvil_level += 1


func to_dict() -> Dictionary:
	return {
		"unlocked": unlocked,
		"anvil_level": anvil_level,
		"anvil_exp": anvil_exp,
		"upgrades": SerializationUtil.count_map_to_dict(upgrades),
	}


static func from_dict(data: Dictionary) -> AnvilData:
	var anvil: AnvilData = AnvilData.new()
	anvil.unlocked = SerializationUtil.get_bool(data, "unlocked", false)
	anvil.anvil_level = maxi(1, SerializationUtil.get_int(data, "anvil_level", 1))
	anvil.anvil_exp = maxf(0.0, SerializationUtil.get_float(data, "anvil_exp", 0.0))
	anvil.upgrades = SerializationUtil.get_count_map(data, "upgrades")
	return anvil
