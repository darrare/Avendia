class_name CraftingBenchData
extends RefCounted
## Account-wide Crafting Bench state (AccountData.crafting_bench): Forge + Synthesis queue,
## Craftsmanship Mastery and upgrades. Rules arrive in Phase 6 (docs/GameplayFeatures/crafting_bench.md).

var unlocked: bool = false
var craftsmanship_level: int = 1
var craftsmanship_exp: float = 0.0
## Upgrade track id -> purchased rank (7 tracks).
var upgrades: Dictionary[StringName, int] = {}
## Synthesis queue entries: { recipe_id, remaining_qty, endless, progress_sec, assigned_worker_id }.
var synthesis_queue: Array[Dictionary] = []
## Finished synthesis output waiting for collection: material id -> count.
var output_bin: Dictionary[StringName, int] = {}
## Unix UTC of the last synthesis tick, so it continues while the game is closed.
var last_tick_utc: int = 0
var last_checked_utc: int = 0
## Offline Catch-Up Banner payload (shown when >= 60 s elapsed).
var catchup_summary: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"unlocked": unlocked,
		"craftsmanship_level": craftsmanship_level,
		"craftsmanship_exp": craftsmanship_exp,
		"upgrades": SerializationUtil.count_map_to_dict(upgrades),
		"synthesis_queue": synthesis_queue.duplicate(true),
		"output_bin": SerializationUtil.count_map_to_dict(output_bin),
		"last_tick_utc": last_tick_utc,
		"last_checked_utc": last_checked_utc,
		"catchup_summary": catchup_summary.duplicate(true),
	}


static func from_dict(data: Dictionary) -> CraftingBenchData:
	var bench: CraftingBenchData = CraftingBenchData.new()
	bench.unlocked = SerializationUtil.get_bool(data, "unlocked", false)
	bench.craftsmanship_level = maxi(1, SerializationUtil.get_int(data, "craftsmanship_level", 1))
	bench.craftsmanship_exp = maxf(0.0, SerializationUtil.get_float(data, "craftsmanship_exp", 0.0))
	bench.upgrades = SerializationUtil.get_count_map(data, "upgrades")
	for entry: Variant in SerializationUtil.get_array(data, "synthesis_queue"):
		if entry is Dictionary:
			var queued: Dictionary = entry
			bench.synthesis_queue.append(queued.duplicate(true))
	bench.output_bin = SerializationUtil.get_count_map(data, "output_bin")
	bench.last_tick_utc = maxi(0, SerializationUtil.get_int(data, "last_tick_utc", 0))
	bench.last_checked_utc = maxi(0, SerializationUtil.get_int(data, "last_checked_utc", 0))
	bench.catchup_summary = SerializationUtil.get_dict(data, "catchup_summary").duplicate(true)
	return bench
