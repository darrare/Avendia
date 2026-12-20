extends Node
## Combat math singleton. Every class uses these identical formulas: there are no
## hidden per-class multipliers (docs/MASTER_SPEC.md §4, docs/CONTENT_CLASSES.md §0).
##
## Clean 2-line universal core stats:
##   STR: Physical Damage & Armor %       + Gathering Yield %
##   DEX: Attack/Cast Speed %             + Gathering Speed %
##   INT: Magical Damage & Crit Chance %  + Rare Drop Chance %
##   WIS: Resource Regen & Haste %        + Bonus Gather Proc %
##   VIT: Pure Max HP

# --- Tuning constants (per point of effective core stat) -------------------
const BASE_HP: float = 100.0
const HP_PER_LEVEL: float = 10.0
const HP_PER_VIT: float = 15.0

## Every character's own attack (level-scaled). Weapon ATK and flat ATK bonuses are added on top.
const UNARMED_ATTACK: float = 10.0
const UNARMED_ATTACK_PER_LEVEL: float = 2.0

const PHYSICAL_DMG_PER_STR: float = 0.02
const ARMOR_RATING_PER_STR: float = 1.0
const GATHER_YIELD_PER_STR: float = 0.01

const ATTACK_SPEED_PER_DEX: float = 0.008
const GATHER_SPEED_PER_DEX: float = 0.01

const MAGICAL_DMG_PER_INT: float = 0.02
const CRIT_CHANCE_PER_INT: float = 0.0025
const RARE_DROP_PER_INT: float = 0.005

const RESOURCE_REGEN_PER_WIS: float = 0.015
const HASTE_RATING_PER_WIS: float = 1.0
const BONUS_GATHER_PROC_PER_WIS: float = 0.005

const BASE_CRIT_CHANCE: float = 0.05
const BASE_CRIT_DAMAGE: float = 1.5 ## 150% crit damage multiplier
const MEGA_CRIT_BONUS: float = 1.0 ## +100% flat crit damage on Mega-Crit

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


## Base cooldown shortened by Haste (Haste is already multiplicatively capped < 100%).
func scale_cooldown(base_cooldown: float, haste: float) -> float:
	return base_cooldown * (1.0 - clampf(haste, 0.0, 0.95))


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
	stats.max_hp = maxi(1, roundi(hp * (1.0 + modifiers.get_value(StatIds.MAX_HP_PCT))))

	stats.base_attack = UNARMED_ATTACK + UNARMED_ATTACK_PER_LEVEL * level_offset
	stats.base_attack += modifiers.get_value(StatIds.WEAPON_ATK) + modifiers.get_value(StatIds.FLAT_ATK)

	# STR: Physical Damage & Armor % + Gathering Yield %
	stats.physical_damage_mult = 1.0 + PHYSICAL_DMG_PER_STR * float(stats.strength) + modifiers.get_value(StatIds.PHYSICAL_DMG_PCT)
	var armor_rating: float = modifiers.get_value(StatIds.ARMOR) + ARMOR_RATING_PER_STR * float(stats.strength)
	stats.armor = combine_multiplicative(rating_to_percent(armor_rating, ARMOR_RATING_K), modifiers.get_value(StatIds.ARMOR_PCT))
	stats.gather_yield = GATHER_YIELD_PER_STR * float(stats.strength) + modifiers.get_value(StatIds.GATHER_YIELD_PCT)

	# DEX: Attack/Cast Speed % + Gathering Speed %
	stats.attack_speed = ATTACK_SPEED_PER_DEX * float(stats.dexterity) + modifiers.get_value(StatIds.ATTACK_SPEED)
	stats.gather_speed = GATHER_SPEED_PER_DEX * float(stats.dexterity) + modifiers.get_value(StatIds.GATHER_SPEED_PCT)

	# INT: Magical Damage & Crit Chance % + Rare Drop Chance %
	stats.magical_damage_mult = 1.0 + MAGICAL_DMG_PER_INT * float(stats.intelligence) + modifiers.get_value(StatIds.MAGICAL_DMG_PCT)
	stats.crit_chance = BASE_CRIT_CHANCE + CRIT_CHANCE_PER_INT * float(stats.intelligence) + modifiers.get_value(StatIds.CRIT_CHANCE)
	stats.rare_drop_chance = RARE_DROP_PER_INT * float(stats.intelligence) + modifiers.get_value(StatIds.RARE_DROP_PCT)

	# WIS: Resource Regen & Haste % + Bonus Gather Proc %
	stats.resource_regen = RESOURCE_REGEN_PER_WIS * float(stats.wisdom) + modifiers.get_value(StatIds.RESOURCE_GEN)
	stats.haste = combine_multiplicative(rating_to_percent(HASTE_RATING_PER_WIS * float(stats.wisdom), HASTE_RATING_K), modifiers.get_value(StatIds.HASTE))
	stats.bonus_gather_proc = clampf(BONUS_GATHER_PROC_PER_WIS * float(stats.wisdom) + modifiers.get_value(StatIds.BONUS_GATHER_PROC), 0.0, 1.0)

	# Secondaries
	stats.crit_damage = BASE_CRIT_DAMAGE + modifiers.get_value(StatIds.CRIT_DMG)
	stats.magic_resist = combine_multiplicative(rating_to_percent(modifiers.get_value(StatIds.MAGIC_RES), MAGIC_RES_RATING_K), modifiers.get_value(StatIds.MAGIC_RES_PCT))
	stats.damage_reduction = modifiers.get_value(StatIds.DAMAGE_REDUCTION)
	stats.move_speed_mult = maxf(0.1, 1.0 + modifiers.get_value(StatIds.MOVE_SPEED))
	stats.power_rating = compute_power_rating(stats)
	return stats


## Expected damage per second (reference 1 hit/s at 100% coefficient): base attack x the
## better of Physical/Magical multipliers x (1 + attack speed) x expected Crit/Mega-Crit.
func compute_power_rating(stats: DerivedStats) -> float:
	var crit_p: float = clampf(stats.crit_chance, 0.0, 1.0)
	var mega_p: float = clampf(stats.crit_chance - 1.0, 0.0, 1.0)
	var crit_mult: float = (1.0 - crit_p) + crit_p * (stats.crit_damage + mega_p * MEGA_CRIT_BONUS)
	var damage_mult: float = maxf(stats.physical_damage_mult, stats.magical_damage_mult)
	return stats.base_attack * damage_mult * (1.0 + maxf(stats.attack_speed, -0.9)) * crit_mult


## Fraction of Max HP regenerated per second `seconds_since_damage` after the last hit taken.
func out_of_combat_regen_rate(seconds_since_damage: float) -> float:
	if seconds_since_damage < REGEN_DELAY:
		return 0.0
	var ramp: float = clampf((seconds_since_damage - REGEN_DELAY) / REGEN_RAMP_SECONDS, 0.0, 1.0)
	return lerpf(REGEN_MIN_RATE, REGEN_MAX_RATE, ramp)


# --- Outgoing hits & crits -------------------------------------------------

## Rolls an outgoing hit: base attack x skill coefficient x stat damage multiplier
## x extra multiplier x variance, then Crit / Mega-Crit.
func roll_hit(stats: DerivedStats, damage_coeff: float, damage_type: StringName, extra_multiplier: float = 1.0) -> HitData:
	var hit: HitData = HitData.new()
	hit.damage_type = damage_type
	hit.power_rating = stats.power_rating
	hit.crit_tier = roll_crit_tier(stats.crit_chance)
	var variance: float = randf_range(DAMAGE_VARIANCE_MIN, DAMAGE_VARIANCE_MAX)
	var raw: float = stats.base_attack * damage_coeff * stats.get_damage_mult(damage_type) * extra_multiplier * variance
	hit.raw_amount = maxf(1.0, raw * get_crit_multiplier(hit.crit_tier, stats.crit_damage))
	return hit


## Crit Chance may exceed 100%: the excess above 100% is the Mega-Crit chance.
func roll_crit_tier(crit_chance: float) -> HitData.CritTier:
	if randf() >= crit_chance:
		return HitData.CritTier.NORMAL
	var mega_chance: float = clampf(crit_chance - 1.0, 0.0, 1.0)
	if mega_chance > 0.0 and randf() < mega_chance:
		return HitData.CritTier.MEGA_CRIT
	return HitData.CritTier.CRIT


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
