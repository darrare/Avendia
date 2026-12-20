class_name SalvageRules
extends RefCounted
## Salvage & Field Auto-Salvage (docs/GameplayFeatures/anvil.md §C): gear converts to Zone Scrap by
## zone and rarity, never by what was invested. Crafted mats, Catalysts, Masterwork levels and spent
## Essences are never refunded (+20 salvages like +0). Yield is
##   floor(zone_base_scrap[zone][rarity] x (1 + 0.01 x anvil_salvage_yield + mastery_bonus)),
## and is always strictly less than the item's crafting cost. Dropped Legendaries guarantee 1 matching
## Zone Essence; Rare / Epic roll for one against Essence Extraction. Locked and equipped gear is immune.

## Base Zone 1 scrap per rarity (COMMON..LEGENDARY). ASSUMPTION: the spec gives no table; these sit well
## under Zone 1 crafting costs (6-16 materials). Later zones multiply by ZONE_SCRAP_GROWTH per zone.
const ZONE_1_BASE_SCRAP: Array[int] = [1, 2, 4, 7, 12]
const ZONE_SCRAP_GROWTH: float = 3.0
## Zone Scrap is paid in each zone's band log (ASSUMPTION: no dedicated scrap material is specified).
const ZONE_SCRAP_MATERIALS: Array[StringName] = [&"mat_orchard_log", &"mat_orchard_log", &"mat_orchard_log", &"mat_orchard_log"]
const ZONE_ESSENCES: Array[StringName] = [&"ess_z1_verdant", &"ess_z2_molten", &"ess_z3_sky", &"ess_z4_astral"]
## ASSUMPTION: base Zone Essence chance when salvaging Rare / Epic gear, before Essence Extraction.
const ESSENCE_CHANCE_RARE: float = 0.02
const ESSENCE_CHANCE_EPIC: float = 0.08
const TRACK_SALVAGE_YIELD: StringName = &"anvil_salvage_yield"
const TRACK_ESSENCE_EXTRACT: StringName = &"anvil_essence_extract"
## Anvil Mastery bonuses: [level, cumulative value] (anvil.md §D).
const MASTERY_YIELD: Array[Vector2] = [Vector2(2, 0.05), Vector2(8, 0.15), Vector2(16, 0.30)]
const MASTERY_ESSENCE: Array[Vector2] = [Vector2(6, 0.05), Vector2(12, 0.15), Vector2(19, 0.30)]
## Anvil Mastery EXP per salvaged piece by rarity (ASSUMPTION).
const EXP_PER_RARITY: Array[int] = [5, 10, 25, 60, 150]


static func refundable_only(materials: Dictionary[StringName, int]) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for material_id: StringName in materials:
		var material: MaterialDef = ItemCatalog.get_material(material_id)
		if material == null or not material.is_never_refunded():
			result[material_id] = materials[material_id]
	return result


static func get_zone_tier(item: ItemInstance) -> int:
	if item.zone_tier > 0:
		return item.zone_tier
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	return def.zone_tier if def != null else 1


static func get_base_scrap(zone_tier: int, rarity: StringName) -> int:
	var base: float = float(ZONE_1_BASE_SCRAP[ItemInstance.get_rarity_index(rarity)])
	return roundi(base * pow(ZONE_SCRAP_GROWTH, float(clampi(zone_tier, 1, 4) - 1)))


static func _mastery_bonus(table: Array[Vector2], level: int) -> float:
	var bonus: float = 0.0
	for entry: Vector2 in table:
		if level >= roundi(entry.x):
			bonus = entry.y
	return bonus


static func get_yield_multiplier(account: AccountData) -> float:
	var rank: int = account.anvil.upgrades.get(TRACK_SALVAGE_YIELD, 0)
	return 1.0 + 0.01 * float(rank) + _mastery_bonus(MASTERY_YIELD, account.anvil.anvil_level)


## Scrap quantity (before the crafting-cost cap) for one piece.
static func get_scrap_quantity(account: AccountData, zone_tier: int, rarity: StringName) -> int:
	return floori(float(get_base_scrap(zone_tier, rarity)) * get_yield_multiplier(account))


## Zone Scrap (and a guaranteed Legendary Essence) a piece yields. Essence chances for Rare / Epic are
## rolled by `salvage_to_storage`; this preview shows only the certain part.
static func get_refund(account: AccountData, item: ItemInstance) -> Dictionary[StringName, int]:
	var refund: Dictionary[StringName, int] = {}
	var zone_tier: int = get_zone_tier(item)
	var quantity: int = get_scrap_quantity(account, zone_tier, item.rarity)
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def != null and def.is_craftable():
		var craft_total: int = 0
		for amount: int in def.craft_cost.values():
			craft_total += amount
		quantity = mini(quantity, maxi(craft_total - 1, 0))
	if quantity > 0:
		refund[ZONE_SCRAP_MATERIALS[clampi(zone_tier, 1, 4) - 1]] = quantity
	if item.rarity == ItemInstance.RARITY_LEGENDARY:
		refund[ZONE_ESSENCES[clampi(zone_tier, 1, 4) - 1]] = 1
	return refund


## Chance that salvaging a Rare / Epic piece also yields a Zone Essence.
static func get_essence_chance(account: AccountData, rarity: StringName) -> float:
	var base: float = 0.0
	match rarity:
		ItemInstance.RARITY_RARE:
			base = ESSENCE_CHANCE_RARE
		ItemInstance.RARITY_EPIC:
			base = ESSENCE_CHANCE_EPIC
	var rank: int = account.anvil.upgrades.get(TRACK_ESSENCE_EXTRACT, 0)
	return clampf(base * (1.0 + 0.01 * float(rank) + _mastery_bonus(MASTERY_ESSENCE, account.anvil.anvil_level)), 0.0, 1.0)


## Converts `item` into MaterialStorage scrap + Anvil Mastery EXP. The caller removes the item.
static func salvage_to_storage(account: AccountData, item: ItemInstance) -> Dictionary[StringName, int]:
	var refund: Dictionary[StringName, int] = get_refund(account, item)
	var chance: float = get_essence_chance(account, item.rarity)
	if chance > 0.0 and randf() < chance:
		var essence: StringName = ZONE_ESSENCES[clampi(get_zone_tier(item), 1, 4) - 1]
		refund[essence] = refund.get(essence, 0) + 1
	for material_id: StringName in refund:
		account.material_storage.add(material_id, refund[material_id])
	account.anvil.add_exp(float(EXP_PER_RARITY[ItemInstance.get_rarity_index(item.rarity)]))
	account.changed.emit()
	return refund


## Salvages a bag item. Returns the yield (empty when the item isn't in the bag or its slot is locked).
static func salvage(account: AccountData, uuid: String) -> Dictionary[StringName, int]:
	var item: ItemInstance = account.bag.find_item(uuid)
	if item == null or account.bag.is_item_locked(item):
		return {}
	account.bag.remove_item(uuid)
	return salvage_to_storage(account, item)


## Bulk Rarity Salvage: every unlocked bag piece up to `max_rarity` (Legendaries are never bulk-salvaged).
static func bulk_salvage(account: AccountData, max_rarity: StringName) -> Dictionary[StringName, int]:
	var total: Dictionary[StringName, int] = {}
	var limit: int = mini(ItemInstance.get_rarity_index(max_rarity), ItemInstance.get_rarity_index(ItemInstance.RARITY_EPIC))
	var targets: Array[ItemInstance] = []
	for item: ItemInstance in account.bag.gear:
		if ItemInstance.get_rarity_index(item.rarity) <= limit and not account.bag.is_item_locked(item):
			targets.append(item)
	for item: ItemInstance in targets:
		account.bag.remove_item(item.uuid)
		var refund: Dictionary[StringName, int] = salvage_to_storage(account, item)
		for material_id: StringName in refund:
			total[material_id] = total.get(material_id, 0) + refund[material_id]
	return total
