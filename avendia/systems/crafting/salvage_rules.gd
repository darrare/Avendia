class_name SalvageRules
extends RefCounted
## Salvage: refunds floor(invested base materials x refund rate) (75% base, up to
## 100% with future Enchanting). Catalysts are never refunded. Every item also
## yields a few of its zone reagent by rarity, and Legendary items add 1 Zone
## Catalyst. Refunds go straight into the Material Storage Bank.

## Reagents yielded per rarity (COMMON..LEGENDARY) on top of invested refunds.
const RARITY_YIELD: Array[int] = [1, 2, 3, 5, 8]


static func refundable_only(materials: Dictionary[StringName, int]) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for material_id: StringName in materials:
		var material: MaterialDef = ItemCatalog.get_material(material_id)
		if material == null or not material.is_catalyst:
			result[material_id] = materials[material_id]
	return result


static func get_refund(account: AccountData, item: ItemInstance) -> Dictionary[StringName, int]:
	var refund: Dictionary[StringName, int] = {}
	for material_id: StringName in item.invested_materials:
		var amount: int = floori(float(item.invested_materials[material_id]) * account.salvage_refund_rate)
		if amount > 0:
			refund[material_id] = amount
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def != null and def.masterwork_reagent_id != &"":
		var reagent: StringName = def.masterwork_reagent_id
		refund[reagent] = refund.get(reagent, 0) + RARITY_YIELD[ItemInstance.get_rarity_index(item.rarity)]
	if item.rarity == ItemInstance.RARITY_LEGENDARY:
		var catalyst: StringName = MasterworkRules.get_catalyst(def.zone_tier if def != null else 1)
		refund[catalyst] = refund.get(catalyst, 0) + 1
	return refund


## Salvages a bag item. Returns the refund (empty if the item isn't in the bag).
static func salvage(account: AccountData, uuid: String) -> Dictionary[StringName, int]:
	var item: ItemInstance = account.bag.find_item(uuid)
	if item == null:
		return {}
	var refund: Dictionary[StringName, int] = get_refund(account, item)
	account.bag.remove_item(uuid)
	for material_id: StringName in refund:
		account.storage.add(material_id, refund[material_id])
	return refund
