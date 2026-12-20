class_name LootRoller
extends RefCounted
## Gear building (docs/GameplayFeatures/items_and_loot.md, affixes.md):
## - base percentile: 3-dice Irwin-Hall bell curve shifted upward by Luck,
## - affixes: count by rarity, distinct, slot-eligible, zone-scaled,
## - Legendary (drop-only): 5 affixes + 1 Legendary Efficiency Affix,
## - innate gem sockets: rare chance of 1, very rarely 2 on socket-eligible templates.
## Drop rarity comes from LootGenerator (score R); Crafting Bench rarity is the weighted table below.

const LUCK_FACTOR: float = 0.005
## Chance an eligible template rolls an innate socket, and that it rolls a second one.
const INNATE_SOCKET_CHANCE: float = 0.05
const INNATE_SECOND_SOCKET_CHANCE: float = 0.01
## Crafting Bench output (transitional table until Phase 6): Uncommon to Epic, never Legendary.
const CRAFT_RARITY_WEIGHTS: Array[float] = [0.0, 45.0, 40.0, 15.0, 0.0]


## p_raw = (U1 + U2 + U3) / 3;  p = clamp(p_raw ^ (1 / (1 + Luck * 0.005)), 0, 1)
static func roll_percentile(luck: float) -> float:
	var p_raw: float = (randf() + randf() + randf()) / 3.0
	return clampf(pow(p_raw, 1.0 / (1.0 + maxf(luck, 0.0) * LUCK_FACTOR)), 0.0, 1.0)


static func roll_rarity(weights: Array[float], rare_drop_bonus: float = 0.0) -> StringName:
	var adjusted: Array[float] = []
	var total: float = 0.0
	for i: int in weights.size():
		var weight: float = weights[i] * ((1.0 + maxf(rare_drop_bonus, 0.0)) if i >= 2 else 1.0)
		adjusted.append(weight)
		total += weight
	var pick: float = randf() * total
	for i: int in adjusted.size():
		pick -= adjusted[i]
		if pick < 0.0 and adjusted[i] > 0.0:
			return ItemInstance.RARITIES[i]
	return ItemInstance.RARITIES[adjusted.size() - 1]


static func get_affix_count(rarity: StringName) -> int:
	match rarity:
		ItemInstance.RARITY_UNCOMMON:
			return randi_range(1, 2)
		ItemInstance.RARITY_RARE:
			return 3
		ItemInstance.RARITY_EPIC:
			return randi_range(4, 5)
		ItemInstance.RARITY_LEGENDARY:
			return 5
	return 0


## Builds an item with a given rarity and base percentile (drops and crafts).
static func create_item(def: ItemDef, rarity: StringName, percentile: float) -> ItemInstance:
	var item: ItemInstance = ItemInstance.new()
	item.uuid = ItemInstance.generate_uuid()
	item.def_id = def.id
	item.zone_tier = def.zone_tier
	item.rarity = rarity
	if def.gem_sockets > 0 and randf() < INNATE_SOCKET_CHANCE:
		item.socket_count = mini(2 if randf() < INNATE_SECOND_SOCKET_CHANCE else 1, mini(def.gem_sockets, ItemInstance.MAX_SOCKETS))
	item.base_percentile = clampf(percentile, 0.0, 1.0)
	item.rolled_base_value = round_value(def.base_stat_type, lerpf(def.base_min, def.base_max, item.base_percentile))
	var candidates: Array[AffixDef] = []
	for affix: AffixDef in ItemCatalog.get_affixes(false):
		if affix.allows_slot(def.slot_type):
			candidates.append(affix)
	candidates.shuffle()
	for i: int in mini(get_affix_count(rarity), candidates.size()):
		var affix: AffixDef = candidates[i]
		var value: float = randf_range(affix.tier1_min, affix.tier1_max) * affix.get_zone_multiplier(def.zone_tier)
		item.standard_affixes.append({"affix_id": String(affix.id), "value": round_value(affix.stat_key, value), "spike_count": 0})
	if rarity == ItemInstance.RARITY_LEGENDARY:
		var legendaries: Array[AffixDef] = []
		for affix: AffixDef in ItemCatalog.get_affixes(true):
			if affix.required_archetype == &"" or def.required_archetype == &"" or affix.required_archetype == def.required_archetype:
				legendaries.append(affix)
		if not legendaries.is_empty():
			item.legendary_affix_id = legendaries[randi() % legendaries.size()].id
	return item


## Percent stats keep 3 decimals (0.034 = 3.4%); flat stats are whole numbers.
static func round_value(stat_id: StringName, value: float) -> float:
	if StatIds.is_percent(stat_id):
		return snappedf(value, 0.001)
	return float(roundi(value))
