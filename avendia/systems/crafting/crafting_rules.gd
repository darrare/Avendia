class_name CraftingRules
extends RefCounted
## Unified Crafting Anvil: free-will crafting gated only by materials and gold.
## Crafted base rolls land in the 25th-75th percentile; a zone's Boss Crafting
## Augment (aug_zone1_greenhollow for Zone 1) unlocks the 76th-100th.

const PERCENTILE_FLOOR: float = 0.25
const PERCENTILE_CAP: float = 0.75
const PERCENTILE_CAP_AUGMENTED: float = 1.0
const ZONE_AUGMENTS: Array[StringName] = [&"aug_zone1_greenhollow", &"aug_zone2", &"aug_zone3", &"aug_zone4"]


static func get_augment_id(zone_tier: int) -> StringName:
	return ZONE_AUGMENTS[clampi(zone_tier, 1, ZONE_AUGMENTS.size()) - 1]


static func get_percentile_range(account: AccountData, def: ItemDef) -> Vector2:
	var cap: float = PERCENTILE_CAP_AUGMENTED if account.has_augment(get_augment_id(def.zone_tier)) else PERCENTILE_CAP
	return Vector2(PERCENTILE_FLOOR, cap)


static func can_craft(account: AccountData, def: ItemDef) -> String:
	if def.craft_cost.is_empty():
		return "No Anvil recipe"
	if not account.has_materials(def.craft_cost):
		return "Not enough materials"
	if account.gold < def.craft_gold:
		return "Not enough gold"
	if account.bag.get_free_slots() <= 0:
		return "Bag is full"
	return ""


## Bell-curve roll remapped into the Anvil's allowed percentile window.
static func roll_crafted_percentile(account: AccountData, def: ItemDef, luck: float) -> float:
	var window: Vector2 = get_percentile_range(account, def)
	return window.x + LootRoller.roll_percentile(luck) * (window.y - window.x)


## Crafts into the bag. Returns the item, or null (check can_craft for why).
static func craft(account: AccountData, def: ItemDef, luck: float, rare_drop_bonus: float) -> ItemInstance:
	if can_craft(account, def) != "":
		return null
	account.consume_materials(def.craft_cost)
	account.spend_gold(def.craft_gold)
	var rarity: StringName = LootRoller.roll_rarity(LootRoller.CRAFT_RARITY_WEIGHTS, rare_drop_bonus)
	var item: ItemInstance = LootRoller.create_item(def, rarity, roll_crafted_percentile(account, def, luck))
	item.add_invested(SalvageRules.refundable_only(def.craft_cost))
	account.bag.add_item(item)
	return item
