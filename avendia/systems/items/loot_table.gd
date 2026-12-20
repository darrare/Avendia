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
## gear_chance: per-roll chance of a gear drop (offline monsters use the lower Zone 1 rate).
static func roll_zone1(luck: float, rare_drop: float, gold_find: float, gear_chance: float = GEAR_CHANCE, archetype: StringName = &"") -> Array[LootPayload]:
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
	if randf() < gear_chance:
		drops.append(roll_gear(luck, rare_drop, &"", archetype))
	return drops


## One defeat of `def` credited as `kills` kills (Overkill / Multi-Kill): gold, the
## signature and secondary materials roll once per kill, gear and catalyst once.
## `gear_chance` < 0 uses the monster's own chance (offline play passes a lower one).
## Chance per monster defeated of a Healing Draught drop (potions are readily available).
const HEAL_DROP_CHANCE: float = 0.07
const HEAL_DROP_POTION: StringName = &"pot_heal_t1"


static func roll_enemy(def: EnemyDef, kills: int, luck: float, rare_drop: float, gold_find: float, gear_chance: float = -1.0, archetype: StringName = &"") -> Array[LootPayload]:
	var drops: Array[LootPayload] = []
	var gold: int = 0
	var signature: int = 0
	var secondary: int = 0
	var heals: int = 0
	for i: int in maxi(kills, 1):
		if randf() < HEAL_DROP_CHANCE * (1.0 + maxf(rare_drop, 0.0)):
			heals += 1
		gold += randi_range(def.gold_min, def.gold_max)
		if def.signature_drop_id != &"" and randf() < def.signature_chance:
			signature += 1
		if def.secondary_drop_id != &"" and randf() < def.secondary_chance:
			secondary += 1
	gold = roundi(float(gold) * (1.0 + maxf(gold_find, 0.0)))
	if gold > 0:
		drops.append(LootPayload.gold(gold))
	if signature > 0:
		drops.append(LootPayload.stack(def.signature_drop_id, signature))
	if secondary > 0:
		drops.append(LootPayload.stack(def.secondary_drop_id, secondary))
	if heals > 0:
		drops.append(LootPayload.stack(HEAL_DROP_POTION, heals))
	if def.catalyst_chance > 0.0 and randf() < def.catalyst_chance * (1.0 + maxf(rare_drop, 0.0)):
		drops.append(LootPayload.stack(&"cat_verdant_essence", 1))
	var chance: float = def.gear_chance if gear_chance < 0.0 else gear_chance
	if randf() < chance * (1.0 + maxf(rare_drop, 0.0)):
		var gear: LootPayload = roll_enemy_gear(def, luck, archetype)
		if gear != null:
			drops.append(gear)
	return drops


## One piece of T1 gear from the monster's slot filter and rarity list.
## Items this class can use (class-restricted pieces of other classes are excluded).
static func usable_items(archetype: StringName) -> Array[ItemDef]:
	var result: Array[ItemDef] = []
	for item_def: ItemDef in ItemCatalog.get_all_items():
		if archetype == &"" or item_def.required_archetype == &"" or item_def.required_archetype == archetype:
			result.append(item_def)
	return result


static func roll_enemy_gear(def: EnemyDef, luck: float, archetype: StringName = &"") -> LootPayload:
	var pool: Array[ItemDef] = []
	for item_def: ItemDef in usable_items(archetype):
		var is_weapon: bool = item_def.slot_type == EquipmentSlots.MAINHAND or item_def.slot_type == EquipmentSlots.OFFHAND
		if def.gear_slot_filter == &"WEAPON" and not is_weapon:
			continue
		if def.gear_slot_filter == &"ARMOR" and is_weapon:
			continue
		pool.append(item_def)
	if pool.is_empty():
		return null
	var item_def: ItemDef = pool[randi() % pool.size()]
	var rarity: StringName = def.gear_rarities[randi() % def.gear_rarities.size()] if not def.gear_rarities.is_empty() else ItemInstance.RARITY_COMMON
	return LootPayload.gear(LootRoller.create_item(item_def, rarity, LootRoller.roll_percentile(luck)))


static func roll_gear(luck: float, rare_drop: float, rarity: StringName = &"", archetype: StringName = &"") -> LootPayload:
	var defs: Array[ItemDef] = usable_items(archetype)
	var def: ItemDef = defs[randi() % defs.size()]
	var item: ItemInstance
	if rarity == &"":
		item = LootRoller.roll_drop(def, luck, rare_drop)
	else:
		item = LootRoller.create_item(def, rarity, LootRoller.roll_percentile(luck))
	return LootPayload.gear(item)


## Debug loot burst (F8): gear of every rarity, crafting materials, catalysts,
## potions and gold, enough to try the Anvil, Masterworking and Salvage.
static func roll_debug_burst(luck: float, rare_drop: float, archetype: StringName = &"") -> Array[LootPayload]:
	var drops: Array[LootPayload] = []
	for rarity: StringName in ItemInstance.RARITIES:
		drops.append(roll_gear(luck, rare_drop, rarity, archetype))
	for material_id: StringName in BASIC_MATERIALS:
		drops.append(LootPayload.stack(material_id, 20))
	for reagent: StringName in REAGENTS:
		drops.append(LootPayload.stack(reagent, 40))
	drops.append(LootPayload.stack(&"cat_verdant_essence", 3))
	drops.append(LootPayload.stack(&"pot_atk_t1", 3))
	drops.append(LootPayload.stack(&"pot_luck_t1", 2))
	drops.append(LootPayload.gold(1000))
	return drops
