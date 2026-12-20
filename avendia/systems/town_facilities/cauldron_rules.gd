class_name CauldronRules
extends RefCounted
## Greenhollow Brewing Cauldrons (docs/CONTENT_ZONE1.md §2): tiers, bays, queueing,
## timed brewing (also catch-up for offline time), collecting and upgrades.
## Every function returns "" on success or a reason string.

const BASE_BREW_SECONDS: float = 10.0
const TIER_NAMES: Array[String] = ["Copper Kettle", "Bubbling Alembic", "Alchemist's Vat", "Astral Distillery"]
const TIER_SPEED: Array[float] = [1.0, 1.5, 2.2, 3.0]
const TIER_DOUBLE_CHANCE: Array[float] = [0.0, 0.10, 0.20, 0.35]
const TIER_CAPACITY: Array[int] = [100, 500, 2500, 10000]
## Cost to REACH tier index+1 (index 0 = the quest-granted Copper Kettle).
const TIER_GOLD: Array[int] = [0, 500, 2000, 6000]
const TIER_MATERIALS: Array[Dictionary] = [
	{},
	{&"mat_slime_gel": 25},
	{&"mat_pollen_dust": 60},
	{&"cat_verdant_essence": 5},
]
## Bays 2 and 3 (index 0/1): Gold + monster drops (amounts are a design assumption).
const BAY_GOLD: Array[int] = [300, 1000]
const BAY_MATERIALS: Array[Dictionary] = [
	{&"mat_slime_gel": 15},
	{&"mat_pollen_dust": 30},
]


static func get_brew_seconds(tier: int) -> float:
	return BASE_BREW_SECONDS / TIER_SPEED[clampi(tier, 1, 4) - 1]


static func get_double_chance(tier: int) -> float:
	return TIER_DOUBLE_CHANCE[clampi(tier, 1, 4) - 1]


static func get_capacity(tier: int) -> int:
	return TIER_CAPACITY[clampi(tier, 1, 4) - 1]


static func get_tier_name(tier: int) -> String:
	return TIER_NAMES[clampi(tier, 1, 4) - 1]


static func is_bay_open(account: AccountData, bay_index: int) -> bool:
	return account.cauldron.is_bay_open(bay_index, account.quests.has_flag(UnlockFlags.CAULDRON_BAY_1))


## How many more brews of `recipe` fit in the bay and the account can pay for.
static func get_max_queueable(account: AccountData, bay_index: int, recipe: BrewRecipeDef) -> int:
	var bay: CauldronBay = account.cauldron.bays[bay_index]
	var room: int = get_capacity(account.cauldron.tier) - bay.queued
	var affordable: int = room
	for material_id: StringName in recipe.inputs:
		affordable = mini(affordable, floori(float(account.get_material_count(material_id)) / float(recipe.inputs[material_id])))
	return maxi(0, mini(room, affordable))


static func can_queue(account: AccountData, bay_index: int, recipe: BrewRecipeDef, count: int) -> String:
	if bay_index < 0 or bay_index >= CauldronData.BAY_COUNT or not is_bay_open(account, bay_index):
		return "Bay locked"
	if recipe == null or count <= 0:
		return "Nothing to brew"
	if account.cauldron.tier < recipe.required_tier:
		return "Needs %s (Tier %d)" % [get_tier_name(recipe.required_tier), recipe.required_tier]
	var bay: CauldronBay = account.cauldron.bays[bay_index]
	if not bay.is_idle() and bay.recipe_id != recipe.id:
		return "Bay busy: collect or cancel first"
	if bay.ready > 0:
		return "Collect the finished brew first"
	if bay.queued + count > get_capacity(account.cauldron.tier):
		return "Exceeds queue capacity"
	if not account.has_materials(_scaled(recipe.inputs, count)):
		return "Not enough materials"
	return ""


static func queue(account: AccountData, bay_index: int, recipe: BrewRecipeDef, count: int) -> String:
	var reason: String = can_queue(account, bay_index, recipe, count)
	if reason != "":
		return reason
	account.consume_materials(_scaled(recipe.inputs, count))
	var bay: CauldronBay = account.cauldron.bays[bay_index]
	if bay.queued <= 0:
		bay.progress = 0.0
	bay.recipe_id = recipe.id
	bay.queued += count
	account.changed.emit()
	return ""


## Cancels the queue and refunds the inputs of every unfinished brew.
static func cancel(account: AccountData, bay_index: int) -> String:
	var bay: CauldronBay = account.cauldron.bays[bay_index]
	var recipe: BrewRecipeDef = RecipeCatalog.get_recipe(bay.recipe_id)
	if recipe == null or bay.queued <= 0:
		return "Nothing queued"
	for material_id: StringName in recipe.inputs:
		account.storage.add(material_id, recipe.inputs[material_id] * bay.queued)
	bay.queued = 0
	bay.progress = 0.0
	if bay.ready <= 0:
		bay.recipe_id = &""
	account.changed.emit()
	return ""


## Runs every open bay for `seconds`. Returns the outputs finished (output id -> units)
## so the caller can report BREW quest progress.
static func advance(account: AccountData, seconds: float) -> Dictionary[StringName, int]:
	var finished: Dictionary[StringName, int] = {}
	if seconds <= 0.0:
		return finished
	var cauldron: CauldronData = account.cauldron
	var brew_time: float = get_brew_seconds(cauldron.tier)
	var double_chance: float = get_double_chance(cauldron.tier)
	for i: int in CauldronData.BAY_COUNT:
		var bay: CauldronBay = cauldron.bays[i]
		if bay.queued <= 0:
			continue
		var recipe: BrewRecipeDef = RecipeCatalog.get_recipe(bay.recipe_id)
		if recipe == null:
			bay.queued = 0
			continue
		bay.progress += seconds
		var done: int = mini(bay.queued, floori(bay.progress / brew_time))
		if done <= 0:
			continue
		bay.progress -= float(done) * brew_time
		bay.queued -= done
		var units: int = 0
		for n: int in done:
			units += recipe.output_count * (2 if randf() < double_chance else 1)
		bay.ready += units
		finished[recipe.output_id] = finished.get(recipe.output_id, 0) + units
		if bay.queued <= 0:
			bay.progress = 0.0
	if not finished.is_empty():
		account.changed.emit()
	return finished


## Moves finished brews into the Material Storage Bank (materials) or the Shared Bag
## (potions). Returns the reason it failed, or "".
static func collect(account: AccountData, bay_index: int) -> String:
	var bay: CauldronBay = account.cauldron.bays[bay_index]
	if bay.ready <= 0:
		return "Nothing to collect"
	var recipe: BrewRecipeDef = RecipeCatalog.get_recipe(bay.recipe_id)
	if recipe == null:
		bay.ready = 0
		return "Unknown recipe"
	if ItemCatalog.is_potion(recipe.output_id):
		if not PotionBeltRules.try_stock(recipe.output_id, bay.ready) and not account.bag.add_stack(recipe.output_id, bay.ready):
			return "Bag is full"
	else:
		account.storage.add(recipe.output_id, bay.ready)
	bay.ready = 0
	if bay.queued <= 0:
		bay.recipe_id = &""
	account.changed.emit()
	return ""


static func get_tier_upgrade_cost(next_tier: int) -> Dictionary[StringName, int]:
	var cost: Dictionary[StringName, int] = {}
	var raw: Dictionary = TIER_MATERIALS[clampi(next_tier, 1, 4) - 1]
	for material_id: Variant in raw:
		cost[StringName(str(material_id))] = int(raw[material_id])
	return cost


## Recipes usable before the cauldron tutorial quest (Bubbling Beginnings) is complete.
const TUTORIAL_RECIPES: Array[StringName] = [&"brew_herbal_resin", &"brew_pot_heal_t1"]


static func is_tutorial_done(account: AccountData) -> bool:
	return account.quests.has_flag(UnlockFlags.CAULDRON_TUTORIAL_DONE)


static func is_recipe_visible(account: AccountData, recipe: BrewRecipeDef) -> bool:
	return is_tutorial_done(account) or TUTORIAL_RECIPES.has(recipe.id)


static func can_upgrade_tier(account: AccountData) -> String:
	if not is_tutorial_done(account):
		return "Finish Bubbling Beginnings first"
	var next: int = account.cauldron.tier + 1
	if next > 4:
		return "Fully upgraded"
	if account.gold < TIER_GOLD[next - 1]:
		return "Needs %d gold" % TIER_GOLD[next - 1]
	if not account.has_materials(get_tier_upgrade_cost(next)):
		return "Not enough materials"
	return ""


static func upgrade_tier(account: AccountData) -> String:
	var reason: String = can_upgrade_tier(account)
	if reason != "":
		return reason
	var next: int = account.cauldron.tier + 1
	account.spend_gold(TIER_GOLD[next - 1])
	account.consume_materials(get_tier_upgrade_cost(next))
	account.cauldron.tier = next
	account.changed.emit()
	return ""


static func get_bay_cost(extra_index: int) -> Dictionary[StringName, int]:
	var cost: Dictionary[StringName, int] = {}
	var raw: Dictionary = BAY_MATERIALS[clampi(extra_index, 0, 1)]
	for material_id: Variant in raw:
		cost[StringName(str(material_id))] = int(raw[material_id])
	return cost


static func can_unlock_bay(account: AccountData) -> String:
	if not is_tutorial_done(account):
		return "Finish Bubbling Beginnings first"
	var index: int = account.cauldron.extra_bays
	if index >= 2:
		return "All bays unlocked"
	if account.gold < BAY_GOLD[index]:
		return "Needs %d gold" % BAY_GOLD[index]
	if not account.has_materials(get_bay_cost(index)):
		return "Not enough materials"
	return ""


static func unlock_bay(account: AccountData) -> String:
	var reason: String = can_unlock_bay(account)
	if reason != "":
		return reason
	var index: int = account.cauldron.extra_bays
	account.spend_gold(BAY_GOLD[index])
	account.consume_materials(get_bay_cost(index))
	account.cauldron.extra_bays += 1
	account.changed.emit()
	return ""


## Brew time that passed since the last tick (also offline), capped at 7 days.
static func catch_up(account: AccountData, now: int) -> Dictionary[StringName, int]:
	var cauldron: CauldronData = account.cauldron
	var elapsed: int = 0 if cauldron.last_tick_utc <= 0 else clampi(now - cauldron.last_tick_utc, 0, EfficiencyRates.MAX_OFFLINE_CAP_SECONDS)
	cauldron.last_tick_utc = now
	return advance(account, float(elapsed))


static func _scaled(inputs: Dictionary[StringName, int], count: int) -> Dictionary[StringName, int]:
	var scaled: Dictionary[StringName, int] = {}
	for material_id: StringName in inputs:
		scaled[material_id] = inputs[material_id] * count
	return scaled
