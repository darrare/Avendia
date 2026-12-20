class_name LootContext
extends RefCounted
## The killer's loot-relevant stats for one drop roll (docs/GameplayFeatures/items_and_loot.md):
## DROP_RATE (INT, gear, potions) scales drop frequency, DROP_RARITY feeds the rarity score R,
## LUCK shifts base-roll quality. INT never feeds R.

var luck: float = 0.0
var drop_rate: float = 0.0
## Character DROP_RARITY score (gear, potions, Monolith); boss bonuses are added on top.
var drop_rarity: float = 0.0
var gold_find: float = 0.0
## Class id: gear drops are filtered to the character's class (&"" = every class).
var archetype: StringName = &""
## >= 0 caps the per-entry chance of GEAR entries (offline play uses the lower Zone 1 rate).
var gear_chance_cap: float = -1.0
## Boss tier 1..10 (only used by bosses with `boss_rarity_bonus_per_tier`).
var boss_tier: int = 1


static func from_combat(combat: PlayerCombatState, new_archetype: StringName) -> LootContext:
	var context: LootContext = LootContext.new()
	context.luck = combat.modifiers.get_value(StatIds.LUCK)
	context.drop_rate = combat.stats.drop_rate
	context.drop_rarity = combat.stats.drop_rarity
	context.gold_find = combat.modifiers.get_value(StatIds.GOLD_FIND)
	context.archetype = new_archetype
	return context
