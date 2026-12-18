class_name LootTable
extends RefCounted
## Zone 1 drop rolls. Training dummies use the Zone 1 table until real enemies
## arrive (Phase 5A); each gear drop rolls the luck-adjusted bell curve.

const GEAR_CHANCE: float = 0.4
const POTION_CHANCE: float = 0.1
const REAGENT_CHANCE: float = 0.35
const CATALYST_CHANCE: float = 0.05
const BASIC_MATERIALS: Array[StringName] = [&"mat_slime_gel", &"mat_pollen_dust", &"mat_amber_honey", &"mat_sunpetal", &"mat_dewcap_shroom", &"mat_orchard_log", &"mat_amber_sap"]
const REAGENTS: Array[StringName] = [&"mat_herbal_resin", &"mat_treated_plank"]


## luck: LUCK stat; rare_drop: INT Rare Drop Chance %; gold_find: GOLD_FIND %.
static func roll_zone1(luck: float, rare_drop: float, gold_find: float) -> Array[LootPayload]:
	var drops: Array[LootPayload] = []
	drops.append(LootPayload.gold(roundi(randf_range(8.0, 20.0) * (1.0 + maxf(gold_find, 0.0)))))
	drops.append(LootPayload.stack(BASIC_MATERIALS[randi() % BASIC_MATERIALS.size()], randi_range(1, 3)))
	if randf() < REAGENT_CHANCE:
		drops.append(LootPayload.stack(REAGENTS[randi() % REAGENTS.size()], randi_range(1, 2)))
	if randf() < CATALYST_CHANCE:
		drops.append(LootPayload.stack(&"cat_verdant_essence", 1))
	if randf() < POTION_CHANCE:
		var potions: Array[PotionDef] = ItemCatalog.get_all_potions()
		if not potions.is_empty():
			drops.append(LootPayload.stack(potions[randi() % potions.size()].id, 1))
	if randf() < GEAR_CHANCE:
		drops.append(roll_gear(luck, rare_drop))
	return drops


static func roll_gear(luck: float, rare_drop: float, rarity: StringName = &"") -> LootPayload:
	var defs: Array[ItemDef] = ItemCatalog.get_all_items()
	var def: ItemDef = defs[randi() % defs.size()]
	var item: ItemInstance
	if rarity == &"":
		item = LootRoller.roll_drop(def, luck, rare_drop)
	else:
		item = LootRoller.create_item(def, rarity, LootRoller.roll_percentile(luck))
	return LootPayload.gear(item)


## Debug loot burst (F8): gear of every rarity, crafting materials, catalysts,
## potions and gold, enough to try the Anvil, Masterworking and Salvage.
static func roll_debug_burst(luck: float, rare_drop: float) -> Array[LootPayload]:
	var drops: Array[LootPayload] = []
	for rarity: StringName in ItemInstance.RARITIES:
		drops.append(roll_gear(luck, rare_drop, rarity))
	for material_id: StringName in BASIC_MATERIALS:
		drops.append(LootPayload.stack(material_id, 20))
	for reagent: StringName in REAGENTS:
		drops.append(LootPayload.stack(reagent, 40))
	drops.append(LootPayload.stack(&"cat_verdant_essence", 3))
	drops.append(LootPayload.stack(&"pot_atk_t1", 3))
	drops.append(LootPayload.stack(&"pot_luck_t1", 2))
	drops.append(LootPayload.gold(1000))
	return drops
