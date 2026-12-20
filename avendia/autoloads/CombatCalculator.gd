extends Node
## Combat math singleton. Every class uses these identical formulas: there are no
## hidden per-class multipliers (docs/MASTER_SPEC.md §4, docs/CONTENT_CLASSES.md §0).
##
## Clean 2-line universal core stats (docs/master_spec.md §4):
##   STR: Physical ATK & Armor %          + Gathering Yield %
##   DEX: Attack/Cast Speed %             + Gathering Speed %
##   INT: Magical ATK & Crit Chance %     + Drop Rate % (how often, not rarity)
##   WIS: Resource Regen & Haste %        + Bonus Gather Proc %
##   VIT: Pure Max HP
## Every damage source scales off ATK = stat-driven Physical/Magical ATK + WEAPON_ATK + flat ATK.

# --- Tuning constants (per point of effective core stat) -------------------
const BASE_HP: float = 100.0
const HP_PER_LEVEL: float = 10.0
const HP_PER_VIT: float = 15.0

## Every character's own attack (level-scaled). Weapon ATK and flat ATK bonuses are added on top.
const UNARMED_ATTACK: float = 10.0
const UNARMED_ATTACK_PER_LEVEL: float = 2.0

## Flat ATK per point of STR (Physical ATK) / INT (Magical ATK).
const ATK_PER_STR: float = 0.25
const ARMOR_RATING_PER_STR: float = 1.0
const GATHER_YIELD_PER_STR: float = 0.01

const ATTACK_SPEED_PER_DEX: float = 0.008
const GATHER_SPEED_PER_DEX: float = 0.01

const ATK_PER_INT: float = 0.25
const CRIT_CHANCE_PER_INT: float = 0.0025
const DROP_RATE_PER_INT: float = 0.005
## Every level grants +3 Core Stat Points (and 1 Skill Point); allocated into STR/DEX/INT/WIS/VIT only.
const CORE_POINTS_PER_LEVEL: int = 3

const RESOURCE_REGEN_PER_WIS: float = 0.015
const HASTE_RATING_PER_WIS: float = 1.0
const BONUS_GATHER_PROC_PER_WIS: float = 0.005

const BASE_CRIT_CHANCE: float = 0.05
const BASE_CRIT_DAMAGE: float = 1.5 ## 150% crit damage multiplier
const MEGA_CRIT_BONUS: float = 1.0 ## +100% flat crit damage on Mega-Crit
const MAX_CRIT_CHANCE: float = 2.0 ## 100% crit + 100% Mega-Crit chance hard cap

## Rating -> % curve: rating / (rating + K). Never reaches 100%.
const ARMOR_RATING_K: float = 300.0
const MAGIC_RES_RATING_K: float = 300.0
const HASTE_RATING_K: float = 300.0

## Out-of-combat HP regeneration: nothing for REGEN_DELAY seconds after the last hit taken,
## then it ramps from REGEN_MIN_RATE to REGEN_MAX_RATE (fraction of Max HP per second)
## over REGEN_RAMP_SECONDS.
const REGEN_DELAY: float = 4.0
const REGEN_RAMP_SECONDS: float = 6.0
const REGEN_MIN_RATE: float = 0.01
const REGEN_MAX_RATE: float = 0.05

## Outgoing damage spread (MapleStory-style damage range).
const DAMAGE_VARIANCE_MIN: float = 0.9
const DAMAGE_VARIANCE_MAX: float = 1.1

## simulate_equip_delta() weights (ASSUMPTION: shares of time a tempo / opener stat is worth).
const EQUIP_TEMPO_WEIGHT: float = 0.25
const EQUIP_FIRST_STRIKE_WEIGHT: float = 0.25


# --- Core formulas ---------------------------------------------------------

## Multiplicative stacking for Armor, Magic Res, Haste and Damage Reduction.
func combine_multiplicative(a: float, b: float) -> float:
	return 1.0 - (1.0 - clampf(a, 0.0, 1.0)) * (1.0 - clampf(b, 0.0, 1.0))


func rating_to_percent(rating: float, k: float) -> float:
	if rating <= 0.0:
		return 0.0
	return rating / (rating + k)


## Final Damage = max(1, Raw * (1 - Armor/Res%) * (1 - Damage Reduction%))
func compute_incoming_damage(raw_damage: float, mitigation: float, damage_reduction: float) -> int:
	var final_damage: float = raw_damage * (1.0 - clampf(mitigation, 0.0, 1.0)) * (1.0 - clampf(damage_reduction, 0.0, 1.0))
	return maxi(1, roundi(final_damage))


## Base cooldown shortened by Haste and Cooldown Reduction (distinct stats that combine
## multiplicatively, so cooldowns never reach 0s).
func scale_cooldown(base_cooldown: float, haste: float, cooldown_reduction: float = 0.0) -> float:
	return base_cooldown * (1.0 - clampf(combine_multiplicative(haste, cooldown_reduction), 0.0, 0.95))


## Animation locks / cast times shortened by Attack & Cast Speed.
func scale_action_time(base_time: float, attack_speed: float) -> float:
	return base_time / (1.0 + maxf(attack_speed, -0.5))


## Resource generation and regeneration scaled by WIS Resource Regen %.
func scale_resource_gain(amount: float, resource_regen: float) -> float:
	return amount * (1.0 + maxf(resource_regen, -1.0))


func compute_derived_stats(core: CoreStats, level: int, modifiers: StatModifiers) -> DerivedStats:
	var stats: DerivedStats = DerivedStats.new()
	stats.strength = _apply_pct(core.strength, modifiers.get_value(StatIds.STR) , modifiers.get_value(StatIds.STR_PCT))
	stats.dexterity = _apply_pct(core.dexterity, modifiers.get_value(StatIds.DEX), modifiers.get_value(StatIds.DEX_PCT))
	stats.intelligence = _apply_pct(core.intelligence, modifiers.get_value(StatIds.INT), modifiers.get_value(StatIds.INT_PCT))
	stats.wisdom = _apply_pct(core.wisdom, modifiers.get_value(StatIds.WIS), modifiers.get_value(StatIds.WIS_PCT))
	stats.vitality = _apply_pct(core.vitality, modifiers.get_value(StatIds.VIT), modifiers.get_value(StatIds.VIT_PCT))
	var level_offset: float = float(maxi(level, 1) - 1)

	# VIT: pure Max HP
	var hp: float = BASE_HP + HP_PER_LEVEL * level_offset + HP_PER_VIT * float(stats.vitality)
	stats.max_hp = maxi(1, roundi((hp + modifiers.get_value(StatIds.MAX_HP)) * (1.0 + modifiers.get_value(StatIds.MAX_HP_PCT))))

	# ATK = stat-driven ATK (level base + STR / INT) + WEAPON_ATK + flat ATK, then % ATK bonuses.
	var level_attack: float = UNARMED_ATTACK + UNARMED_ATTACK_PER_LEVEL * level_offset
	var flat_attack: float = modifiers.get_value(StatIds.WEAPON_ATK) + modifiers.get_value(StatIds.FLAT_ATK)
	stats.base_attack = level_attack + flat_attack
	stats.physical_attack = maxf(1.0, (stats.base_attack + ATK_PER_STR * float(stats.strength)) * (1.0 + modifiers.get_value(StatIds.PHYSICAL_DMG_PCT)))
	stats.magical_attack = maxf(1.0, (stats.base_attack + ATK_PER_INT * float(stats.intelligence)) * (1.0 + modifiers.get_value(StatIds.MAGICAL_DMG_PCT)))

	# STR: Physical ATK (above) & Armor % + Gathering Yield %
	var armor_rating: float = modifiers.get_value(StatIds.ARMOR) + ARMOR_RATING_PER_STR * float(stats.strength)
	stats.armor = combine_multiplicative(rating_to_percent(armor_rating, ARMOR_RATING_K), modifiers.get_value(StatIds.ARMOR_PCT))
	stats.gather_yield = GATHER_YIELD_PER_STR * float(stats.strength) + modifiers.get_value(StatIds.GATHER_YIELD_PCT)

	# DEX: Attack/Cast Speed % + Gathering Speed %
	stats.attack_speed = ATTACK_SPEED_PER_DEX * float(stats.dexterity) + modifiers.get_value(StatIds.ATTACK_SPEED)
	stats.gather_speed = GATHER_SPEED_PER_DEX * float(stats.dexterity) + modifiers.get_value(StatIds.GATHER_SPEED_PCT)

	# INT: Magical ATK (above) & Crit Chance % + Drop Rate % (frequency only; rarity is DROP_RARITY)
	stats.crit_chance = clampf(BASE_CRIT_CHANCE + CRIT_CHANCE_PER_INT * float(stats.intelligence) + modifiers.get_value(StatIds.CRIT_CHANCE), 0.0, MAX_CRIT_CHANCE)
	stats.drop_rate = DROP_RATE_PER_INT * float(stats.intelligence) + modifiers.get_value(StatIds.DROP_RATE)
	stats.drop_rarity = modifiers.get_value(StatIds.DROP_RARITY)

	# WIS: Resource Regen & Haste % + Bonus Gather Proc %
	stats.resource_regen = RESOURCE_REGEN_PER_WIS * float(stats.wisdom) + modifiers.get_value(StatIds.RESOURCE_GEN)
	stats.haste = combine_multiplicative(rating_to_percent(HASTE_RATING_PER_WIS * float(stats.wisdom), HASTE_RATING_K), modifiers.get_value(StatIds.HASTE))
	stats.bonus_gather_proc = clampf(BONUS_GATHER_PROC_PER_WIS * float(stats.wisdom) + modifiers.get_value(StatIds.BONUS_GATHER_PROC), 0.0, 1.0)

	# Secondaries
	stats.cooldown_reduction = clampf(modifiers.get_value(StatIds.COOLDOWN_REDUCTION), 0.0, 0.95)
	stats.first_strike_dmg = modifiers.get_value(StatIds.FIRST_STRIKE_DMG)
	stats.crit_damage = BASE_CRIT_DAMAGE + modifiers.get_value(StatIds.CRIT_DMG)
	stats.magic_resist = combine_multiplicative(rating_to_percent(modifiers.get_value(StatIds.MAGIC_RES), MAGIC_RES_RATING_K), modifiers.get_value(StatIds.MAGIC_RES_PCT))
	stats.damage_reduction = modifiers.get_value(StatIds.DAMAGE_REDUCTION)
	stats.move_speed_mult = maxf(0.1, 1.0 + modifiers.get_value(StatIds.MOVE_SPEED))
	stats.power_rating = compute_power_rating(stats)
	return stats


## Expected damage per second (reference 1 hit/s at 100% coefficient): the better of Physical /
## Magical ATK x (1 + attack speed) x expected Crit/Mega-Crit.
func compute_power_rating(stats: DerivedStats) -> float:
	var crit_p: float = clampf(stats.crit_chance, 0.0, 1.0)
	var mega_p: float = clampf(stats.crit_chance - 1.0, 0.0, 1.0)
	var crit_mult: float = (1.0 - crit_p) + crit_p * (stats.crit_damage + mega_p * MEGA_CRIT_BONUS)
	return maxf(stats.physical_attack, stats.magical_attack) * (1.0 + maxf(stats.attack_speed, -0.9)) * crit_mult


## Fraction of Max HP regenerated per second `seconds_since_damage` after the last hit taken.
func out_of_combat_regen_rate(seconds_since_damage: float) -> float:
	if seconds_since_damage < REGEN_DELAY:
		return 0.0
	var ramp: float = clampf((seconds_since_damage - REGEN_DELAY) / REGEN_RAMP_SECONDS, 0.0, 1.0)
	return lerpf(REGEN_MIN_RATE, REGEN_MAX_RATE, ramp)


# --- Outgoing hits & crits -------------------------------------------------

## Rolls an outgoing hit: ATK (Physical / Magical) x skill coefficient x extra multiplier
## x variance, then Crit / Mega-Crit.
func roll_hit(stats: DerivedStats, damage_coeff: float, damage_type: StringName, extra_multiplier: float = 1.0) -> HitData:
	var hit: HitData = HitData.new()
	hit.damage_type = damage_type
	hit.power_rating = stats.power_rating
	hit.crit_tier = roll_crit_tier(stats.crit_chance)
	var variance: float = randf_range(DAMAGE_VARIANCE_MIN, DAMAGE_VARIANCE_MAX)
	var raw: float = stats.get_attack(damage_type) * damage_coeff * extra_multiplier * variance
	hit.raw_amount = maxf(1.0, raw * get_crit_multiplier(hit.crit_tier, stats.crit_damage))
	return hit


## Crit Chance may exceed 100%: the excess above 100% is the Mega-Crit chance (capped at 200% total).
func roll_crit_tier(crit_chance: float) -> HitData.CritTier:
	crit_chance = minf(crit_chance, MAX_CRIT_CHANCE)
	if randf() >= crit_chance:
		return HitData.CritTier.NORMAL
	var mega_chance: float = clampf(crit_chance - 1.0, 0.0, 1.0)
	if mega_chance > 0.0 and randf() < mega_chance:
		return HitData.CritTier.MEGA_CRIT
	return HitData.CritTier.CRIT


# --- Equip comparison (Effective Damage / Defense) ----------------------------------

## Expected damage output of `stats` for one damage type: ATK x expected Crit / Mega-Crit x
## attack speed, plus weighted tempo (Haste + Cooldown Reduction) and First Strike.
func compute_effective_damage(stats: DerivedStats, modifiers: StatModifiers, damage_type: StringName) -> float:
	var crit_p: float = clampf(stats.crit_chance, 0.0, 1.0)
	var mega_p: float = clampf(stats.crit_chance - 1.0, 0.0, 1.0)
	var crit_mult: float = (1.0 - crit_p) + crit_p * (stats.crit_damage + mega_p * MEGA_CRIT_BONUS)
	var speed: float = 1.0 + maxf(stats.attack_speed, -0.9)
	var tempo_stat: float = clampf(combine_multiplicative(stats.haste, stats.cooldown_reduction), 0.0, 0.95)
	var tempo: float = 1.0 + EQUIP_TEMPO_WEIGHT * (1.0 / (1.0 - tempo_stat) - 1.0)
	var first_strike: float = 1.0 + EQUIP_FIRST_STRIKE_WEIGHT * modifiers.get_value(StatIds.FIRST_STRIKE_DMG)
	return stats.get_attack(damage_type) * crit_mult * speed * tempo * first_strike


## Effective HP: Max HP over the average Armor / Magic Res and Damage Reduction mitigation.
func compute_effective_defense(stats: DerivedStats) -> float:
	var mitigation: float = (stats.armor + stats.magic_resist) * 0.5
	return float(stats.max_hp) / maxf(0.05, (1.0 - mitigation) * (1.0 - stats.damage_reduction))


## Simulates swapping `candidate` into `slot` (null = unequip) for the combat state's character:
## {"damage_pct": float, "defense_pct": float, "stat_diff": Dictionary[StringName, float]}.
## Percentages are the relative change in Effective Damage / Effective Defense; stat_diff lists
## the exact +/- change of every stat (modifier keys plus derived ATK, MAX_HP).
func simulate_equip_delta(combat: PlayerCombatState, slot: StringName, candidate: ItemInstance) -> Dictionary:
	var damage_type: StringName = StatIds.MAGICAL if combat.class_def.primary_damage_stat == StatIds.INT else StatIds.PHYSICAL
	var before_modifiers: StatModifiers = combat.modifiers
	var before: DerivedStats = combat.stats
	var simulated: EquipmentStats = EquipmentStats.compute_with_override(combat.character, slot, candidate)
	var after_modifiers: StatModifiers = combat.build_modifiers(simulated)
	var after: DerivedStats = compute_derived_stats(combat.character.core_stats, combat.character.level, after_modifiers)

	var damage_before: float = compute_effective_damage(before, before_modifiers, damage_type)
	var damage_after: float = compute_effective_damage(after, after_modifiers, damage_type)
	var defense_before: float = compute_effective_defense(before)
	var defense_after: float = compute_effective_defense(after)

	var diff: Dictionary[StringName, float] = {}
	for stat_id: StringName in StatModifiers.union_keys(before_modifiers, after_modifiers):
		var delta: float = after_modifiers.get_value(stat_id) - before_modifiers.get_value(stat_id)
		if absf(delta) > 0.00001:
			diff[stat_id] = delta
	_add_diff(diff, &"ATK", after.get_attack(damage_type) - before.get_attack(damage_type))
	_add_diff(diff, &"MAX_HP", float(after.max_hp - before.max_hp))
	return {
		"damage_pct": (damage_after / maxf(damage_before, 0.0001) - 1.0) * 100.0,
		"defense_pct": (defense_after / maxf(defense_before, 0.0001) - 1.0) * 100.0,
		"stat_diff": diff,
	}


func _add_diff(diff: Dictionary[StringName, float], key: StringName, delta: float) -> void:
	if absf(delta) > 0.00001:
		diff[key] = delta


## Mega-Crit adds a flat +100% to the crit damage multiplier (200% -> 300%).
func get_crit_multiplier(tier: HitData.CritTier, crit_damage: float) -> float:
	match tier:
		HitData.CritTier.CRIT:
			return crit_damage
		HitData.CritTier.MEGA_CRIT:
			return crit_damage + MEGA_CRIT_BONUS
	return 1.0


func _apply_pct(base_value: int, flat_bonus: float, pct_bonus: float) -> int:
	return maxi(0, roundi((float(base_value) + flat_bonus) * (1.0 + pct_bonus)))
