class_name GatherTable
extends RefCounted
## Zone 1 safe-platform gathering nodes (docs/CONTENT_ZONE1.md §3) and the harvest
## math shared by manual gathering, Auto Gather Mode and offline simulation.
## Phase 5A can promote this static table to MapDef/def resources.
##
## Stat hooks (all from DerivedStats): Gathering Speed shortens the tick, Gathering
## Yield scales the amount, INT Rare Drop Chance scales the bonus drop and WIS
## Bonus Gather Proc doubles a tick's yield.

const SUNPETAL: StringName = &"node_z1_sunpetal"
const ORCHARD: StringName = &"node_z1_orchard"
const DEWCAP: StringName = &"node_z1_dewcap"
## Light Zone 1 mining: small amounts of Copper Ore for the Cauldron's Copper Flux. Smelting
## and metallurgy stay a Zone 2 (Ironpeak Crags) mechanic.
const COPPER: StringName = &"node_z1_copper"
const NODE_IDS: Array[StringName] = [SUNPETAL, ORCHARD, DEWCAP, COPPER]
const DEFAULT_NODE: StringName = SUNPETAL
## Prospector's Instinct (leg_univ_gather): every Nth Gather Mode tick doubles.
const LEGENDARY_TICK_INTERVAL: int = 5


static func is_valid(node_id: StringName) -> bool:
	return NODE_IDS.has(node_id)


static func get_display_name(node_id: StringName) -> String:
	match node_id:
		ORCHARD:
			return "Orchard Pine Tree"
		DEWCAP:
			return "Glowing Toadstool"
		COPPER:
			return "Mossy Copper Vein"
	return "Sunpetal Patch"


## Seconds per harvest tick at 100% efficiency and no Gathering Speed.
static func get_base_tick_time(node_id: StringName) -> float:
	match node_id:
		SUNPETAL:
			return 2.0
		COPPER:
			return 3.5
	return 2.5


static func get_primary_material(node_id: StringName) -> StringName:
	match node_id:
		ORCHARD:
			return &"mat_orchard_log"
		DEWCAP:
			return &"mat_dewcap_shroom"
		COPPER:
			return &"mat_copper_ore"
	return &"mat_sunpetal"


static func get_bonus_material(node_id: StringName) -> StringName:
	match node_id:
		ORCHARD:
			return &"mat_amber_sap"
		DEWCAP:
			return &"cat_verdant_essence"
		COPPER:
			return &"mat_copper_ore"
	return &"mat_dewcap_shroom"


static func get_bonus_chance(node_id: StringName) -> float:
	match node_id:
		ORCHARD:
			return 0.05
		DEWCAP:
			return 0.04
		COPPER:
			return 0.0
	return 0.08


## Seconds per tick: base / (1 + Gathering Speed) / efficiency (Auto 75%, Offline 10%).
static func get_tick_time(node_id: StringName, stats: DerivedStats, efficiency: float) -> float:
	return get_base_tick_time(node_id) / maxf(0.1, 1.0 + stats.gather_speed) / maxf(efficiency, 0.01)


## One harvest tick. `tick_index` is 1-based; `legendary_double` enables Prospector's
## Instinct for this tick source (Gather Mode only).
static func roll_tick(node_id: StringName, stats: DerivedStats, tick_index: int, legendary_double: bool) -> Array[LootPayload]:
	var payloads: Array[LootPayload] = []
	var scaled: float = float(randi_range(1, 2)) * (1.0 + maxf(stats.gather_yield, 0.0))
	var amount: int = floori(scaled)
	if randf() < scaled - float(amount):
		amount += 1
	var multiplier: int = 1
	if randf() < stats.bonus_gather_proc:
		multiplier += 1
	if legendary_double and tick_index % LEGENDARY_TICK_INTERVAL == 0:
		multiplier += 1
	payloads.append(LootPayload.stack(get_primary_material(node_id), maxi(1, amount) * multiplier))
	if randf() < get_bonus_chance(node_id) * (1.0 + maxf(stats.rare_drop_chance, 0.0)):
		payloads.append(LootPayload.stack(get_bonus_material(node_id), 1))
	return payloads
