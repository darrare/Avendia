class_name PlayerCombatState
extends RefCounted
## Live combat state of the controlled character: HP, class resource (Rage/Mana),
## cooldowns/charges, timed buffs, skill-tree effects and derived stats. Transient;
## persistent fields are written back into CharacterData (which owns serialization).

signal stats_changed
signal damage_taken(amount: int)
signal defeated
## Skill tree, spec loadout or level changed (HUD costs, tree UI, charges).
signal progression_changed
## Gear or potion belt changed (paper doll, belt HUD).
signal equipment_changed
## EXP gained or a level reached (HUD EXP bar and level-up toast).
signal experience_changed(levels_gained: int)
## Seismic Overdrive (leg_war_rage_dump): the player should emit its shockwave.
signal shockwave_requested(size: Vector2, damage_coeff: float)

## Sandbox/debug: flat crit chance added by the Overcrit toggle (F2).
const DEBUG_OVERCRIT_BONUS: float = 1.5

var character: CharacterData
var class_def: ClassJobDef
var stats: DerivedStats
var talents: TalentEffects
## Equipped gear totals and active Legendary Efficiency Affix ids.
var equipment: EquipmentStats
## Every bonus feeding `stats` (talents + gear + potions + buffs + debug); read for
## non-derived keys such as LIFE_ON_HIT_PCT, MAX_RESOURCE, LUCK or BOSS_DMG.
var modifiers: StatModifiers
## Aegis Conversion shield (absorbs damage before HP); decays after SHIELD_DURATION.
var shield: float = 0.0
var current_hp: int = 1
var current_resource: float = 0.0
var buffs: Array[TimedBuff] = []
var debug_overcrit: bool = false
## Output efficiency of this character's actions: 1.0 manual, EfficiencyRates.AUTO
## (0.75) under Auto Mode. Scales outgoing damage; gathering uses it for tick time.
var efficiency: float = EfficiencyRates.MANUAL

var _cooldowns: Dictionary[StringName, float] = {}
var _cooldown_totals: Dictionary[StringName, float] = {}
## Charges spent and still recharging, for skills with more than 1 charge.
var _charges_used: Dictionary[StringName, int] = {}
var _time_since_combat: float = 999.0
var _time_since_damage: float = 999.0
var _regen_carry: float = 0.0
var _damage_resource_cooldown: float = 0.0
## Combat-state clock for legendary internal cooldowns and windows.
var _clock: float = 0.0
var _shield_expires_at: float = 0.0
var _overcrit_ready_at: float = 0.0
## Seismic Overdrive: [time, rage] spends inside the rolling window.
var _rage_spends: Array[Vector2] = []
## Arcane Equilibrium: the next cast started is empowered; casts stay empowered by id.
var _pending_empower: bool = false
var _empowered_casts: Dictionary[int, bool] = {}
## Arcane Equilibrium low-mana refund, returned once the cast's cost is paid.
var _refund_after_spend: float = 0.0
## Vanguard's Opening: targets already opened on (by instance id) and vulnerability expiry.
var _opened_targets: Dictionary[int, bool] = {}
var _vulnerable_until: Dictionary[int, float] = {}

## Legendary Efficiency Affix tuning (docs/CONTENT_ITEMS_AFFIXES.md §3).
const LEG_OVERCRIT: StringName = &"leg_univ_overcrit"
const LEG_MOBILITY: StringName = &"leg_univ_mobility"
const LEG_EXECUTE: StringName = &"leg_univ_execute"
const LEG_BOSS_OPENER: StringName = &"leg_univ_boss_opener"
const LEG_SUSTAIN: StringName = &"leg_univ_sustain"
const LEG_RAGE_DUMP: StringName = &"leg_war_rage_dump"
const LEG_MANA_WINDOW: StringName = &"leg_mag_mana_window"
const EXECUTE_THRESHOLD: float = 0.3
const SHIELD_DURATION: float = 8.0
## Skill slot 1 (X) is every class's mobility/dash skill.
const MOBILITY_SLOT: int = 1
## Seconds after the last hit dealt/taken that still count as "in combat".
const IN_COMBAT_WINDOW: float = 5.0


func _init(new_character: CharacterData, new_class_def: ClassJobDef) -> void:
	character = new_character
	class_def = new_class_def
	talents = TalentEffects.build(class_def, character.get_active_loadout())
	equipment = EquipmentStats.compute(character)
	recalculate()
	current_resource = clampf(character.current_resource, 0.0, get_max_resource())
	current_hp = stats.max_hp


func get_max_resource() -> float:
	var bonus: float = modifiers.get_value(StatIds.MAX_RESOURCE) if modifiers != null else 0.0
	return class_def.max_resource + bonus


func recalculate() -> void:
	modifiers = StatModifiers.new()
	modifiers.add_all(talents.stat_modifiers)
	modifiers.add_all(equipment.stats)
	for potion_bonus: Dictionary[StringName, float] in get_active_potion_bonuses():
		modifiers.add_all(potion_bonus)
	for buff: TimedBuff in buffs:
		modifiers.add_all(buff.modifiers)
	if debug_overcrit:
		modifiers.add(StatIds.CRIT_CHANCE, DEBUG_OVERCRIT_BONUS)
	stats = CombatCalculator.compute_derived_stats(character.core_stats, character.level, modifiers)
	current_hp = clampi(current_hp, 0, stats.max_hp)
	current_resource = minf(current_resource, get_max_resource())
	stats_changed.emit()


func tick(delta: float) -> void:
	for skill_id: StringName in _cooldowns.keys():
		var remaining: float = _cooldowns[skill_id] - delta
		if remaining > 0.0:
			_cooldowns[skill_id] = remaining
			continue
		_cooldowns.erase(skill_id)
		if _charges_used.has(skill_id):
			# One charge recharged; keep recharging the rest.
			_charges_used[skill_id] -= 1
			if _charges_used[skill_id] > 0:
				_cooldowns[skill_id] = _cooldown_totals[skill_id]
				continue
			_charges_used.erase(skill_id)
		_cooldown_totals.erase(skill_id)

	var expired: bool = false
	for i: int in range(buffs.size() - 1, -1, -1):
		buffs[i].remaining -= delta
		if buffs[i].remaining <= 0.0:
			buffs.remove_at(i)
			expired = true
	if expired:
		recalculate()

	if _tick_potion_belt(delta):
		recalculate()
		equipment_changed.emit()
	_clock += delta
	if shield > 0.0 and _clock >= _shield_expires_at:
		shield = 0.0
		stats_changed.emit()

	_time_since_combat += delta
	_time_since_damage += delta
	_tick_heal_slots(delta)
	_tick_regen(delta)
	_damage_resource_cooldown = maxf(0.0, _damage_resource_cooldown - delta)
	if class_def.passive_regen_per_sec > 0.0:
		gain_resource(class_def.passive_regen_per_sec * delta)
	if class_def.decay_per_sec > 0.0 and _time_since_combat >= class_def.decay_delay:
		current_resource = maxf(0.0, current_resource - class_def.decay_per_sec * delta)
	character.current_resource = current_resource


## Out-of-combat HP regeneration: starts after REGEN_DELAY seconds without taking damage
## and ramps up (CombatCalculator.out_of_combat_regen_rate).
func _tick_regen(delta: float) -> void:
	if current_hp <= 0 or current_hp >= stats.max_hp:
		_regen_carry = 0.0
		return
	var rate: float = CombatCalculator.out_of_combat_regen_rate(_time_since_damage)
	if rate <= 0.0:
		return
	_regen_carry += float(stats.max_hp) * rate * delta
	if _regen_carry >= 1.0:
		var whole: int = floori(_regen_carry)
		_regen_carry -= float(whole)
		heal(whole)


# --- Gear, potions & legendary affixes ---------------------------------------------

## Re-reads equipped gear (after equip / unequip / masterwork).
func refresh_equipment() -> void:
	equipment = EquipmentStats.compute(character)
	recalculate()
	equipment_changed.emit()


func has_legendary(legendary_id: StringName) -> bool:
	return equipment.legendary_ids.has(legendary_id)


func get_legendary_param(legendary_id: StringName, key: StringName, default_value: float) -> float:
	var affix: AffixDef = ItemCatalog.get_affix(legendary_id)
	return affix.get_param(key, default_value) if affix != null else default_value


## Stat bonuses of every running Auto-Potion dose (unlocked belt slots only).
func get_active_potion_bonuses() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		var slot: PotionBeltSlot = character.potion_belt[i]
		var potion: PotionDef = ItemCatalog.get_potion(slot.potion_id) if slot.is_active() else null
		if potion != null and potion.kind == PotionDef.KIND_BUFF:
			result.append(potion.stat_bonuses)
	return result


## Advances every unlocked belt slot by `delta` seconds (0 just starts a dose that
## is due), consuming the next potion whenever a dose expires. Used by the offline
## simulation. Returns true when bonuses changed (call recalculate()).
func advance_potion_belt(delta: float) -> bool:
	return _tick_potion_belt(delta)


## Starts and expires potion doses. Returns true when bonuses changed.
func _tick_potion_belt(delta: float) -> bool:
	var changed: bool = false
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		var slot: PotionBeltSlot = character.potion_belt[i]
		var potion: PotionDef = ItemCatalog.get_potion(slot.potion_id)
		if potion != null and potion.kind == PotionDef.KIND_BUFF and slot.advance(delta, potion.duration_seconds):
			changed = true
	return changed


## Heal slots: `remaining` is the cooldown. Fires automatically below the character's
## auto-heal threshold (online play only; the offline simulation never takes damage).
func _tick_heal_slots(delta: float) -> void:
	var auto_fire: bool = current_hp > 0 and float(current_hp) < float(stats.max_hp) * character.auto_heal_threshold
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		var slot: PotionBeltSlot = character.potion_belt[i]
		var potion: PotionDef = ItemCatalog.get_potion(slot.potion_id)
		if potion == null or potion.kind != PotionDef.KIND_HEAL:
			continue
		slot.remaining = maxf(0.0, slot.remaining - delta)
		if slot.count <= 0 and slot.remaining <= 0.0:
			slot.clear()
			equipment_changed.emit()
	if auto_fire:
		use_heal_potion()


## Drinks a Healing Draught from the belt. Returns false when none is ready (empty,
## cooling down) or HP is already full.
func use_heal_potion() -> bool:
	if current_hp <= 0 or current_hp >= stats.max_hp:
		return false
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		var slot: PotionBeltSlot = character.potion_belt[i]
		var potion: PotionDef = ItemCatalog.get_potion(slot.potion_id)
		if potion == null or potion.kind != PotionDef.KIND_HEAL or slot.count <= 0 or slot.remaining > 0.0:
			continue
		slot.count -= 1
		slot.remaining = potion.heal_cooldown
		heal(potion.heal_amount)
		equipment_changed.emit()
		return true
	return false


## True when a Healing Draught sits on an unlocked belt slot (HUD button visibility).
func has_heal_potion() -> bool:
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		var potion: PotionDef = ItemCatalog.get_potion(character.potion_belt[i].potion_id)
		if potion != null and potion.kind == PotionDef.KIND_HEAL:
			return true
	return false


func get_heal_potion_count() -> int:
	var total: int = 0
	for i: int in mini(character.belt_slots_unlocked, character.potion_belt.size()):
		var potion: PotionDef = ItemCatalog.get_potion(character.potion_belt[i].potion_id)
		if potion != null and potion.kind == PotionDef.KIND_HEAL:
			total += character.potion_belt[i].count
	return total


## Called by SkillController before a cast spends its cost.
func on_cast_starting(skill: SkillDef, slot: int, cost: float) -> void:
	if has_legendary(LEG_MANA_WINDOW) and cost > 0.0 and class_def.resource_type == &"MANA":
		var ratio: float = current_resource / maxf(get_max_resource(), 1.0)
		if ratio > get_legendary_param(LEG_MANA_WINDOW, &"high_ratio", 0.75):
			_pending_empower = true
		elif ratio < get_legendary_param(LEG_MANA_WINDOW, &"low_ratio", 0.25):
			_refund_after_spend = cost * get_legendary_param(LEG_MANA_WINDOW, &"refund", 0.35)
	if slot == MOBILITY_SLOT and has_legendary(LEG_MOBILITY):
		reduce_cooldowns(get_legendary_param(LEG_MOBILITY, &"cdr_seconds", 1.2), skill.id)


## Called by SkillController after the cost was paid.
func on_cast_paid() -> void:
	if _refund_after_spend > 0.0:
		current_resource = minf(get_max_resource(), current_resource + _refund_after_spend)
		_refund_after_spend = 0.0



## Called by SkillBehavior when a new cast id starts.
func on_cast_id_assigned(new_cast_id: int) -> void:
	if _pending_empower:
		_pending_empower = false
		_empowered_casts[new_cast_id] = true
		if _empowered_casts.size() > 32:
			_empowered_casts.erase(_empowered_casts.keys()[0])


## Shortens every running cooldown except `except_skill_id`.
func reduce_cooldowns(seconds: float, except_skill_id: StringName) -> void:
	for skill_id: StringName in _cooldowns.keys():
		if skill_id != except_skill_id:
			_cooldowns[skill_id] = maxf(0.01, _cooldowns[skill_id] - seconds)


## Applies target-dependent bonuses to raw damage before the target mitigates it:
## Boss / Execute affixes, Vanguard's Opening and its vulnerability, Arcane Equilibrium.
func modify_outgoing_hit(hit: HitData, hurtbox: Hurtbox) -> void:
	if not hit.is_damaging:
		return
	var multiplier: float = 1.0
	var target_id: int = hurtbox.get_instance_id()
	if hurtbox.is_boss:
		multiplier *= 1.0 + modifiers.get_value(StatIds.BOSS_DMG)
		if hurtbox.health_ratio >= 1.0:
			_opened_targets.erase(target_id)
		if has_legendary(LEG_BOSS_OPENER) and hit.cast_id != 0 and not _opened_targets.has(target_id):
			_opened_targets[target_id] = true
			multiplier *= 1.0 + get_legendary_param(LEG_BOSS_OPENER, &"bonus", 0.45)
			_vulnerable_until[target_id] = _clock + get_legendary_param(LEG_BOSS_OPENER, &"vuln_duration", 5.0)
		elif _vulnerable_until.get(target_id, -1.0) > _clock:
			multiplier *= 1.0 + get_legendary_param(LEG_BOSS_OPENER, &"vulnerability", 0.1)
	if hurtbox.health_ratio < EXECUTE_THRESHOLD:
		multiplier *= 1.0 + modifiers.get_value(StatIds.EXECUTE_DMG)
	if _empowered_casts.has(hit.cast_id):
		multiplier *= 1.0 + get_legendary_param(LEG_MANA_WINDOW, &"damage_bonus", 0.3)
	hit.raw_amount *= multiplier


## Reaper's Momentum: a kill on a target that was below 30% HP.
func on_target_killed(health_ratio_before: float) -> void:
	if not has_legendary(LEG_EXECUTE) or health_ratio_before >= EXECUTE_THRESHOLD:
		return
	var buff_mods: Dictionary[StringName, float] = {
		StatIds.MOVE_SPEED: get_legendary_param(LEG_EXECUTE, &"move_speed", 0.2),
		StatIds.ATTACK_SPEED: get_legendary_param(LEG_EXECUTE, &"attack_speed", 0.15),
	}
	add_buff(TimedBuff.create(&"leg_reapers_momentum", "Reaper's Momentum", get_legendary_param(LEG_EXECUTE, &"duration", 3.0), buff_mods))


# --- Skill tree & spec loadouts -------------------------------------------------

## Rebuilds talent effects from the active loadout (after any tree/level change).
func refresh_progression() -> void:
	var old_talents: TalentEffects = talents
	talents = TalentEffects.build(class_def, character.get_active_loadout())
	for skill_id: StringName in _charges_used.keys():
		var new_max: int = talents.get_max_charges(skill_id)
		if new_max > 1:
			continue
		# Losing extra charges: if a charge was still available the skill stays
		# ready; otherwise the current recharge becomes its normal cooldown.
		if _charges_used[skill_id] < old_talents.get_max_charges(skill_id):
			_cooldowns.erase(skill_id)
			_cooldown_totals.erase(skill_id)
		_charges_used.erase(skill_id)
	recalculate()
	progression_changed.emit()


func learn_node(node_id: StringName) -> SkillTreeRules.Result:
	var result: SkillTreeRules.Result = SkillTreeRules.rank_up(class_def, character, character.get_active_loadout(), node_id)
	if result == SkillTreeRules.Result.OK:
		refresh_progression()
		AccountManager.report_progress(QuestObjectiveDef.SPEND_SKILL_POINT, &"", 1)
	return result


func refund_node(node_id: StringName, respec_locked: bool) -> SkillTreeRules.Result:
	var result: SkillTreeRules.Result = SkillTreeRules.rank_down(class_def, character.get_active_loadout(), node_id, respec_locked)
	if result == SkillTreeRules.Result.OK:
		refresh_progression()
	return result


func reset_active_loadout(respec_locked: bool) -> SkillTreeRules.Result:
	var result: SkillTreeRules.Result = SkillTreeRules.reset_loadout(character.get_active_loadout(), respec_locked)
	if result == SkillTreeRules.Result.OK:
		refresh_progression()
	return result


func switch_loadout(index: int, respec_locked: bool) -> SkillTreeRules.Result:
	if index == character.active_loadout_index:
		return SkillTreeRules.Result.OK
	var result: SkillTreeRules.Result = SkillTreeRules.switch_loadout(character, index, respec_locked)
	if result == SkillTreeRules.Result.OK:
		refresh_progression()
	return result


## Awards EXP (scaled by the EXP Gain stat) and levels up as it pays for.
func add_experience(base_amount: int) -> void:
	var scaled: int = roundi(float(base_amount) * (1.0 + maxf(modifiers.get_value(StatIds.EXP_GAIN), 0.0)))
	var gained: int = ExperienceRules.add_experience(character, scaled)
	if gained > 0:
		set_level(character.level)
	experience_changed.emit(gained)


## An offline simulation changed the character behind this state's back (level,
## EXP, potion belt): rebuild everything derived from it.
func refresh_after_offline() -> void:
	refresh_progression()
	refresh_equipment()
	restore_full_health()
	experience_changed.emit(0)


## Level changes add HP/attack and skill points; levelling up also fully heals.
func set_level(new_level: int) -> void:
	character.level = maxi(1, new_level)
	refresh_progression()
	restore_full_health()


# --- Resource ----------------------------------------------------------------

func can_afford(cost: float) -> bool:
	return current_resource + 0.0001 >= cost


func try_spend(cost: float) -> bool:
	if cost > 0.0 and cost <= current_resource and has_legendary(LEG_RAGE_DUMP) and class_def.resource_type == &"RAGE":
		_track_rage_spend(cost)
	return _spend(cost)


## Seismic Overdrive: 50+ Rage spent inside 3s triggers a shockwave.
func _track_rage_spend(cost: float) -> void:
	var window: float = get_legendary_param(LEG_RAGE_DUMP, &"window", 3.0)
	_rage_spends.append(Vector2(_clock, cost))
	var total: float = 0.0
	for i: int in range(_rage_spends.size() - 1, -1, -1):
		if _clock - _rage_spends[i].x > window:
			_rage_spends.remove_at(i)
		else:
			total += _rage_spends[i].y
	if total >= get_legendary_param(LEG_RAGE_DUMP, &"rage_threshold", 50.0):
		_rage_spends.clear()
		shockwave_requested.emit(Vector2(get_legendary_param(LEG_RAGE_DUMP, &"width", 180.0), get_legendary_param(LEG_RAGE_DUMP, &"height", 90.0)),
				get_legendary_param(LEG_RAGE_DUMP, &"damage_coeff", 1.2))


func _spend(cost: float) -> bool:
	if not can_afford(cost):
		return false
	current_resource = maxf(0.0, current_resource - cost)
	return true


## Generation/regeneration is always scaled by WIS Resource Regen %.
func gain_resource(amount: float) -> void:
	var scaled: float = CombatCalculator.scale_resource_gain(amount, stats.resource_regen)
	current_resource = clampf(current_resource + scaled, 0.0, get_max_resource())


## True shortly after dealing or taking damage (roster bar auto-collapse).
func is_in_combat() -> bool:
	return _time_since_combat < IN_COMBAT_WINDOW


func register_combat_activity() -> void:
	_time_since_combat = 0.0


# --- Cooldowns & charges ----------------------------------------------------------

## Starts a cooldown, or spends a charge for skills with more than 1 charge
## (charges recharge one at a time, each taking the full haste-scaled cooldown).
func start_cooldown(skill_id: StringName, base_cooldown: float) -> void:
	if base_cooldown <= 0.0:
		return
	var scaled: float = CombatCalculator.scale_cooldown(base_cooldown, stats.haste)
	if talents.get_max_charges(skill_id) > 1:
		_charges_used[skill_id] = _charges_used.get(skill_id, 0) + 1
		if _cooldowns.has(skill_id):
			return
	_cooldowns[skill_id] = scaled
	_cooldown_totals[skill_id] = scaled


func get_max_charges(skill_id: StringName) -> int:
	return talents.get_max_charges(skill_id)


func get_charges(skill_id: StringName) -> int:
	var max_charges: int = get_max_charges(skill_id)
	if max_charges <= 1:
		return 0 if _cooldowns.has(skill_id) else 1
	return max_charges - _charges_used.get(skill_id, 0)


func is_skill_ready(skill_id: StringName) -> bool:
	return get_charges(skill_id) > 0


## Time until the skill can be used again (0 while any charge is available).
func get_cooldown_remaining(skill_id: StringName) -> float:
	if is_skill_ready(skill_id):
		return 0.0
	return _cooldowns.get(skill_id, 0.0)


## 1.0 = just started, 0.0 = ready.
func get_cooldown_ratio(skill_id: StringName) -> float:
	var total: float = _cooldown_totals.get(skill_id, 0.0)
	if total <= 0.0:
		return 0.0
	return clampf(get_cooldown_remaining(skill_id) / total, 0.0, 1.0)


# --- Buffs ---------------------------------------------------------------------

## Re-applying a buff with the same id refreshes it instead of stacking.
func add_buff(buff: TimedBuff) -> void:
	for i: int in range(buffs.size() - 1, -1, -1):
		if buffs[i].buff_id == buff.buff_id:
			buffs.remove_at(i)
	buffs.append(buff)
	recalculate()


func set_debug_overcrit(enabled: bool) -> void:
	debug_overcrit = enabled
	recalculate()


# --- Hits ----------------------------------------------------------------------

## Bloodlust: +X% Physical Damage per current Rage, added to the physical multiplier.
func get_bloodlust_bonus() -> float:
	return modifiers.get_value(StatIds.PHYSICAL_DMG_PER_RAGE) * current_resource


func roll_hit(damage_coeff: float, damage_type: StringName, extra_multiplier: float = 1.0) -> HitData:
	var multiplier: float = extra_multiplier
	var bloodlust: float = get_bloodlust_bonus()
	if damage_type == StatIds.PHYSICAL and bloodlust > 0.0 and stats.physical_damage_mult > 0.0:
		multiplier *= (stats.physical_damage_mult + bloodlust) / stats.physical_damage_mult
	return CombatCalculator.roll_hit(stats, damage_coeff, damage_type, multiplier * efficiency)


## Called by skills for every hit they deliver (combat activity + Life on Hit).
func on_hit_dealt(hit: HitData) -> void:
	register_combat_activity()
	if not hit.is_damaging:
		return
	if hit.is_mega_crit() and has_legendary(LEG_OVERCRIT) and _clock >= _overcrit_ready_at:
		_overcrit_ready_at = _clock + get_legendary_param(LEG_OVERCRIT, &"icd", 1.0)
		current_resource = minf(get_max_resource(), current_resource + get_legendary_param(LEG_OVERCRIT, &"resource", 6.0))
	var life_on_hit: float = float(stats.max_hp) * modifiers.get_value(StatIds.LIFE_ON_HIT_PCT) + modifiers.get_value(StatIds.LIFE_ON_HIT)
	if life_on_hit >= 1.0:
		var amount: int = roundi(life_on_hit)
		var overheal: int = amount - heal(amount)
		if overheal > 0 and has_legendary(LEG_SUSTAIN):
			_add_shield(float(overheal) * get_legendary_param(LEG_SUSTAIN, &"conversion", 0.15))


## Aegis Conversion: shield capped at 20% Max HP, refreshed on gain.
func _add_shield(amount: float) -> void:
	var cap: float = float(stats.max_hp) * get_legendary_param(LEG_SUSTAIN, &"cap_pct", 0.2)
	shield = minf(cap, shield + amount)
	_shield_expires_at = _clock + SHIELD_DURATION
	stats_changed.emit()


func heal(amount: int) -> int:
	if current_hp <= 0 or amount <= 0:
		return 0
	var healed: int = mini(amount, stats.max_hp - current_hp)
	current_hp += healed
	return healed


## Applies the incoming damage formula with this character's Armor/Magic Res and DR.
func take_damage(raw_damage: float, damage_type: StringName) -> int:
	if current_hp <= 0:
		return 0
	var amount: int = CombatCalculator.compute_incoming_damage(raw_damage, stats.get_mitigation(damage_type), stats.damage_reduction)
	if shield > 0.0:
		var absorbed: int = mini(amount, floori(shield))
		shield -= float(absorbed)
		amount -= absorbed
	current_hp = maxi(0, current_hp - amount)
	_time_since_damage = 0.0
	register_combat_activity()
	if class_def.resource_on_damage_taken > 0.0 and _damage_resource_cooldown <= 0.0:
		gain_resource(class_def.resource_on_damage_taken)
		_damage_resource_cooldown = class_def.resource_on_damage_taken_icd
	damage_taken.emit(amount)
	if current_hp == 0:
		defeated.emit()
	return amount


## Blade Wall: the share of mitigated damage sent back to the attacker.
func get_reflected_damage(raw_damage: float, final_amount: int) -> float:
	var reflect: float = modifiers.get_value(StatIds.REFLECT_MITIGATED_PCT)
	if reflect <= 0.0:
		return 0.0
	return maxf(0.0, raw_damage - float(final_amount)) * reflect


func restore_full_health() -> void:
	current_hp = stats.max_hp
