class_name LootTable
extends RefCounted
## Generic Zone 1 drop rolls for training dummies and the F8 debug burst. Real monsters and
## bosses roll through LootGenerator.roll_enemy() from their own EnemyDef loot_table.

const GEAR_CHANCE: float = 0.4
const POTION_CHANCE: float = 0.1
const REAGENT_CHANCE: float = 0.35
const CATALYST_CHANCE: float = 0.05
const BASIC_MATERIALS: Array[StringName] = [&"mat_slime_gel", &"mat_pollen_dust", &"mat_amber_honey", &"mat_sunpetal", &"mat_dewcap_shroom", &"mat_orchard_log", &"mat_amber_sap"]
const REAGENTS: Array[StringName] = [&"mat_herbal_resin", &"mat_treated_plank"]


## Training-dummy loot: gold, a basic material, rare reagents / essence / potions and class gear.
static func roll_zone1(context: LootContext, gear_chance: float = GEAR_CHANCE) -> Array[LootPayload]:
	var drops: Array[LootPayload] = []
	drops.append(LootPayload.gold(roundi(randf_range(8.0, 20.0) * (1.0 + maxf(context.gold_find, 0.0)))))
	drops.append(LootPayload.stack(BASIC_MATERIALS[randi() % BASIC_MATERIALS.size()], randi_range(1, 3)))
	if randf() < REAGENT_CHANCE:
		drops.append(LootPayload.stack(REAGENTS[randi() % REAGENTS.size()], randi_range(1, 2)))
	if randf() < CATALYST_CHANCE:
		drops.append(LootPayload.stack(&"ess_z1_verdant", 1))
	if randf() < POTION_CHANCE:
		var potions: Array[PotionDef] = ItemCatalog.get_all_potions()
		if not potions.is_empty():
			drops.append(LootPayload.stack(potions[randi() % potions.size()].id, 1))
	if randf() < LootGenerator.get_drop_chance(gear_chance, context.drop_rate):
		var gear: LootPayload = roll_gear(context)
		if gear != null:
			drops.append(gear)
	return drops


## One class-usable droppable gear piece (null when the class has none). `rarity` &"" rolls from R.
static func roll_gear(context: LootContext, rarity: StringName = &"") -> LootPayload:
	var defs: Array[ItemDef] = LootGenerator.usable_items(context.archetype)
	if defs.is_empty():
		return null
	var def: ItemDef = defs[randi() % defs.size()]
	var item: ItemInstance
	if rarity == &"":
		item = LootGenerator.roll_item(def, context)
	else:
		item = LootRoller.create_item(def, rarity, LootRoller.roll_percentile(context.luck))
	return LootPayload.gear(item)


## Debug loot burst (F8): gear of every rarity, crafting materials, catalysts,
## potions and gold, enough to try the Anvil, Masterworking and Salvage.
static func roll_debug_burst(context: LootContext) -> Array[LootPayload]:
	var drops: Array[LootPayload] = []
	for rarity: StringName in ItemInstance.RARITIES:
		var gear: LootPayload = roll_gear(context, rarity)
		if gear != null:
			drops.append(gear)
	for material_id: StringName in BASIC_MATERIALS:
		drops.append(LootPayload.stack(material_id, 20))
	for reagent: StringName in REAGENTS:
		drops.append(LootPayload.stack(reagent, 40))
	drops.append(LootPayload.stack(&"ess_z1_verdant", 3))
	drops.append(LootPayload.stack(&"pot_might_1", 3))
	drops.append(LootPayload.stack(&"pot_might_2", 3))
	drops.append(LootPayload.stack(&"pot_heal_t1", 5))
	drops.append(LootPayload.stack(&"pot_luck_t1", 2))
	drops.append(LootPayload.gold(1000))
	return drops
