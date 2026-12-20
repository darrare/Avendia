class_name LootGenerator
extends RefCounted
## Character-driven loot (docs/GameplayFeatures/items_and_loot.md, cross_system_features.md):
##   1. Drop check: final chance = entry chance x (1 + DROP_RATE).
##   2. Rarity: top-down from the score R = DROP_RARITY + boss bonuses, with boss rarity floors.
##   3. Stat quality: the Luck-shifted Irwin-Hall percentile (LootRoller).
## Gear is filtered to the killer's class. The account Loot Filter / Field Auto-Salvage pipeline
## (`filter_drops`) runs on every drop, online and offline. Legendary efficiency affixes are only
## ever rolled here (drop-only); crafting never produces Legendaries.

## P(rarity) = clamp(base x (1 + R x scale), 0, cap) for LEGENDARY, EPIC, RARE, UNCOMMON (top-down).
const LEGENDARY_BASE: float = 0.00001
const LEGENDARY_SCALE: float = 0.09
const LEGENDARY_CAP: float = 0.05
const EPIC_BASE: float = 0.003
const EPIC_SCALE: float = 0.09
const EPIC_CAP: float = 0.25
const RARE_BASE: float = 0.015
const RARE_SCALE: float = 0.07
const RARE_CAP: float = 0.45
const UNCOMMON_BASE: float = 0.18
const UNCOMMON_SCALE: float = 0.015
const UNCOMMON_CAP: float = 0.50

## Greater Augment id the Sylvanus kill can drop that upgrades Field Auto-Salvage to Common-Rare.
const AUTO_SALVAGE_AUGMENT: StringName = &"aug_z1_boss_sylvanus_1"
## Anvil Mastery level that unlocks Field Auto-Salvage for Common drops.
const AUTO_SALVAGE_COMMON_LEVEL: int = 5


## The rarity score R of one kill: character DROP_RARITY plus the boss bonuses of `def`.
static func get_rarity_score(context: LootContext, def: EnemyDef) -> float:
	var score: float = context.drop_rarity
	if def != null and def.is_boss:
		score += def.boss_rarity_bonus + def.boss_rarity_bonus_per_tier * float(maxi(context.boss_tier, 1) - 1)
	return maxf(score, 0.0)


## Probabilities for COMMON, UNCOMMON, RARE, EPIC, LEGENDARY at score `r` (Common is the remainder).
static func get_rarity_probabilities(r: float) -> Array[float]:
	var score: float = maxf(r, 0.0)
	var legendary: float = clampf(LEGENDARY_BASE * (1.0 + score * LEGENDARY_SCALE), 0.0, LEGENDARY_CAP)
	var epic: float = clampf(EPIC_BASE * (1.0 + score * EPIC_SCALE), 0.0, EPIC_CAP)
	var rare: float = clampf(RARE_BASE * (1.0 + score * RARE_SCALE), 0.0, RARE_CAP)
	var uncommon: float = clampf(UNCOMMON_BASE * (1.0 + score * UNCOMMON_SCALE), 0.0, UNCOMMON_CAP)
	var common: float = maxf(0.0, 1.0 - legendary - epic - rare - uncommon)
	return [common, uncommon, rare, epic, legendary]


## Top-down rarity roll from score R; `floor_rarity` (&"" = none) guarantees a minimum rarity.
static func roll_rarity(r: float, floor_rarity: StringName = &"", roll: float = -1.0) -> StringName:
	var probabilities: Array[float] = get_rarity_probabilities(r)
	var pick: float = randf() if roll < 0.0 else roll
	var rarity_index: int = 0
	var cumulative: float = 0.0
	for i: int in range(probabilities.size() - 1, 0, -1):
		cumulative += probabilities[i]
		if pick < cumulative:
			rarity_index = i
			break
	if floor_rarity != &"":
		rarity_index = maxi(rarity_index, ItemInstance.get_rarity_index(floor_rarity))
	return ItemInstance.RARITIES[rarity_index]


## final_drop_chance = entry_base_chance x (1 + DROP_RATE), capped at 1.
static func get_drop_chance(base_chance: float, drop_rate: float) -> float:
	return minf(1.0, base_chance * (1.0 + maxf(drop_rate, 0.0)))


static func can_use(item_def: ItemDef, archetype: StringName) -> bool:
	return archetype == &"" or item_def.required_archetype == &"" or item_def.required_archetype == archetype


## One gear piece: rarity from R (with the floor), quality from LUCK.
static func roll_item(def: ItemDef, context: LootContext, enemy: EnemyDef = null) -> ItemInstance:
	var floor_rarity: StringName = enemy.rarity_floor if enemy != null else &""
	var rarity: StringName = roll_rarity(get_rarity_score(context, enemy), floor_rarity)
	return LootRoller.create_item(def, rarity, LootRoller.roll_percentile(context.luck))


## One defeat of `def` credited as `kills` kills (Overkill / Multi-Kill): gold and the monster-drop
## material roll once per kill, each base loot_table entry once per kill. Drop-only / both items
## appear in loot tables; craft-only and quest-only templates never drop (they are skipped).
static func roll_enemy(def: EnemyDef, kills: int, context: LootContext) -> Array[LootPayload]:
	var drops: Array[LootPayload] = []
	var gold: int = 0
	var monster_drops: int = 0
	var stacks: Dictionary[StringName, int] = {}
	var gear: Array[LootPayload] = []
	for i: int in maxi(kills, 1):
		gold += randi_range(def.gold_min, def.gold_max)
		if def.monster_drop_id != &"" and randf() < get_drop_chance(def.monster_drop_chance, context.drop_rate):
			monster_drops += 1
		for entry: Dictionary in def.loot_table:
			var item_id: StringName = StringName(str(entry.get("item_id", "")))
			var chance: float = entry.get("chance", 0.0)
			var item_def: ItemDef = ItemCatalog.get_item(item_id)
			if item_def != null:
				if not item_def.is_droppable() or not can_use(item_def, context.archetype):
					continue
				if context.gear_chance_cap >= 0.0:
					chance = minf(chance, context.gear_chance_cap)
				if randf() < get_drop_chance(chance, context.drop_rate):
					gear.append(LootPayload.gear(roll_item(item_def, context, def)))
			elif randf() < get_drop_chance(chance, context.drop_rate):
				stacks[item_id] = stacks.get(item_id, 0) + 1
	gold = roundi(float(gold) * (1.0 + maxf(context.gold_find, 0.0)))
	if gold > 0:
		drops.append(LootPayload.gold(gold))
	if monster_drops > 0:
		drops.append(LootPayload.stack(def.monster_drop_id, monster_drops))
	for item_id: StringName in stacks:
		drops.append(LootPayload.stack(item_id, stacks[item_id]))
	drops.append_array(gear)
	return drops


## Droppable gear templates the class can use (other classes' pieces, craft-only and quest-only excluded).
static func usable_items(archetype: StringName) -> Array[ItemDef]:
	var result: Array[ItemDef] = []
	for item_def: ItemDef in ItemCatalog.get_droppable_items():
		if can_use(item_def, archetype):
			result.append(item_def)
	return result


# --- Ground Loot Filter & Field Auto-Salvage -----------------------------------------

## True when ground-filtered gear of `rarity` auto-salvages (rather than being destroyed):
## Common at Anvil Mastery Lv. 5+, Common-Rare with the Sylvanus Greater Augment #1.
static func can_auto_salvage(account: AccountData, rarity: StringName) -> bool:
	var rarity_index: int = ItemInstance.get_rarity_index(rarity)
	if account.has_augment(AUTO_SALVAGE_AUGMENT) and rarity_index <= ItemInstance.get_rarity_index(ItemInstance.RARITY_RARE):
		return true
	return rarity_index == 0 and account.anvil.anvil_level >= AUTO_SALVAGE_COMMON_LEVEL


## Runs the account loot filter over fresh drops (online kills and offline rolls). Gear at or below
## `loot_filter_max_rarity` never reaches the ground / bag: it converts to Zone Scrap in
## MaterialStorage (+ Anvil Mastery EXP) when Auto-Salvage applies, otherwise it is destroyed.
## Returns the drops that remain. `salvaged` (optional) receives the scrap that was banked.
static func filter_drops(account: AccountData, payloads: Array[LootPayload], salvaged: Dictionary[StringName, int] = {}) -> Array[LootPayload]:
	if account.loot_filter_max_rarity == AccountData.LOOT_FILTER_OFF:
		return payloads
	var kept: Array[LootPayload] = []
	for payload: LootPayload in payloads:
		if payload.kind != LootPayload.Kind.GEAR or ItemInstance.get_rarity_index(payload.item.rarity) > account.loot_filter_max_rarity:
			kept.append(payload)
			continue
		if can_auto_salvage(account, payload.item.rarity):
			var scrap: Dictionary[StringName, int] = SalvageRules.salvage_to_storage(account, payload.item)
			for material_id: StringName in scrap:
				salvaged[material_id] = salvaged.get(material_id, 0) + scrap[material_id]
	return kept
