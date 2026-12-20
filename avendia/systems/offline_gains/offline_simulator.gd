class_name OfflineSimulator
extends RefCounted
## Simulates a character's banked offline time in 60-second chunks at the 10%
## offline rate (EfficiencyRates.OFFLINE). Runs on a clone of the character plus
## a PlayerCombatState, so talents, gear, potion buffs, Luck and Rare Drop Chance
## use exactly the live stat math. Call step() a few chunks per frame (GameClock)
## so a 24 h backlog never freezes the main thread, then finish().
##
## Per chunk: start Auto-Potion doses -> produce output for the character's focus
## (kills + EXP + the full Zone 1 loot pool, or gather ticks) -> run the potion
## timers down. EXP, level-ups and consumed potions are committed to the real
## character in finish(); loot goes into the report for the Loot Fountain.

## Seconds to find and reach the next monster between kills.
const TRAVEL_SECONDS: float = 6.0
## Even a perfect build can't clear faster than this (kills per minute, before the offline rate).
const MAX_KILLS_PER_MINUTE: float = 24.0
## Extra damage from the active skills on top of basic attacks.
const SKILL_DPS_FACTOR: float = 1.25
## Offline monsters drop gear less often than live ones (EnemyDef.gear_chance is the live rate).
const GEAR_CHANCE: float = 0.05

var report: OfflineReport = OfflineReport.new()

var _character: CharacterData
var _clone: CharacterData
var _combat: PlayerCombatState
var _remaining: int = 0
var _kill_carry: float = 0.0
var _gather_carry: float = 0.0
var _gather_tick_index: int = 0
var _free_slots: int = 0
var _enemy: EnemyDef
var _map: MapDef
var _known_stacks: Dictionary[StringName, bool] = {}
var _initial_potions: Dictionary[StringName, int] = {}


func _init(character: CharacterData, account: AccountData, elapsed_seconds: int, was_capped: bool) -> void:
	_character = character
	_clone = CharacterData.from_dict(character.to_dict())
	_combat = PlayerCombatState.new(_clone, ClassCatalog.get_class_def(_clone.class_id))
	_remaining = maxi(0, elapsed_seconds)
	_map = MapCatalog.get_map(_clone.map_id)
	_enemy = MapCatalog.get_primary_enemy(_clone.map_id)
	if _enemy == null and _map != null and _map.is_debug:
		_enemy = MapCatalog.get_enemy(&"enemy_z1_slime")
	_free_slots = character.bag.get_free_slots()
	for stack_id: StringName in character.bag.stacks:
		_known_stacks[stack_id] = true
	for slot: PotionBeltSlot in _clone.potion_belt:
		if slot.potion_id != &"":
			_initial_potions[slot.potion_id] = _initial_potions.get(slot.potion_id, 0) + slot.count
	report.character_id = character.character_id
	report.character_name = character.display_name
	report.elapsed_seconds = elapsed_seconds
	report.was_capped = was_capped
	report.cap_seconds = account.offline_cap_seconds
	report.focus = character.auto_focus
	report.start_level = character.level
	report.end_level = character.level


## Simulates up to `max_chunks` chunks. Returns true when the whole backlog is done.
func step(max_chunks: int) -> bool:
	var chunks: int = 0
	while _remaining > 0 and chunks < max_chunks:
		var seconds: int = mini(_remaining, EfficiencyRates.OFFLINE_CHUNK_SECONDS)
		_run_chunk(float(seconds))
		_remaining -= seconds
		chunks += 1
	return _remaining <= 0


## Writes EXP / level / potion belt back to the real character and returns the report.
func finish() -> OfflineReport:
	_character.level = _clone.level
	_character.experience = _clone.experience
	if report.kills > 0 and _enemy != null:
		# Offline kills clear maps and fill Blue kill banks like live ones.
		_character.map_kills[_clone.map_id] = _character.map_kills.get(_clone.map_id, 0) + report.kills
		AccountManager.data.quests.bank_kills(_enemy.id, report.kills)
	for i: int in mini(_character.potion_belt.size(), _clone.potion_belt.size()):
		var source: PotionBeltSlot = _clone.potion_belt[i]
		var target: PotionBeltSlot = _character.potion_belt[i]
		target.potion_id = source.potion_id
		target.count = source.count
		target.remaining = source.remaining
	var left: Dictionary[StringName, int] = {}
	for slot: PotionBeltSlot in _clone.potion_belt:
		if slot.potion_id != &"":
			left[slot.potion_id] = left.get(slot.potion_id, 0) + slot.count
	for potion_id: StringName in _initial_potions:
		var used: int = _initial_potions[potion_id] - left.get(potion_id, 0)
		if used > 0:
			report.potions_consumed[potion_id] = used
	report.end_level = _clone.level
	return report


# --- Chunk -------------------------------------------------------------------------

func _run_chunk(seconds: float) -> void:
	# Start a dose if one is due so its buff counts for this chunk's output.
	if _combat.advance_potion_belt(0.0):
		_combat.recalculate()
	if _clone.auto_focus == AutoWorkflow.FOCUS_GATHER:
		_gather(seconds)
	else:
		_hunt(seconds)
	if _combat.advance_potion_belt(seconds):
		_combat.recalculate()


func _hunt(seconds: float) -> void:
	if _enemy == null:
		return  # Town: nothing to fight.
	_kill_carry += _kills_per_minute() * (seconds / 60.0) * EfficiencyRates.OFFLINE
	var kills: int = floori(_kill_carry)
	_kill_carry -= float(kills)
	var modifiers: StatModifiers = _combat.modifiers
	# Silent Multi-Kill: the same power-rating rule as live play.
	var multi: int = OverkillRules.get_kill_count(_combat.stats.power_rating, _enemy.max_hp)
	for i: int in kills:
		report.kills += multi
		var luck: float = modifiers.get_value(StatIds.LUCK)
		var drops: Array[LootPayload] = LootTable.roll_enemy(_enemy, multi, luck, _combat.stats.rare_drop_chance, modifiers.get_value(StatIds.GOLD_FIND), minf(GEAR_CHANCE, _enemy.gear_chance), _clone.class_id)
		for payload: LootPayload in drops:
			_add_loot(payload)
		_award_exp(_enemy.exp_reward * multi)


func _gather(seconds: float) -> void:
	if _map == null or _map.gather_node_ids.is_empty():
		return  # This map has nothing to harvest.
	var node_id: StringName = _clone.gather_node_id if _map.gather_node_ids.has(_clone.gather_node_id) else _map.gather_node_ids[0]
	var tick_time: float = GatherTable.get_tick_time(node_id, _combat.stats, EfficiencyRates.OFFLINE)
	_gather_carry += seconds / tick_time
	var ticks: int = floori(_gather_carry)
	_gather_carry -= float(ticks)
	var legendary: bool = _combat.has_legendary(&"leg_univ_gather")
	for i: int in ticks:
		_gather_tick_index += 1
		report.gather_ticks += 1
		for payload: LootPayload in GatherTable.roll_tick(node_id, _combat.stats, _gather_tick_index, legendary):
			_add_loot(payload)


func _award_exp(base_amount: int) -> void:
	var scaled: int = roundi(float(base_amount) * (1.0 + maxf(_combat.modifiers.get_value(StatIds.EXP_GAIN), 0.0)))
	if _clone.level >= ExperienceRules.MAX_LEVEL:
		return
	report.exp_gained += scaled
	if ExperienceRules.add_experience(_clone, scaled) > 0:
		_combat.set_level(_clone.level)


## Credits loot to the report, or counts it as left behind if the Shared Bag has no room.
func _add_loot(payload: LootPayload) -> void:
	match payload.kind:
		LootPayload.Kind.GOLD:
			report.gold += payload.amount
		LootPayload.Kind.STACK:
			if not _known_stacks.has(payload.stack_id):
				if _free_slots <= 0:
					report.overflow_count += 1
					return
				_free_slots -= 1
				_known_stacks[payload.stack_id] = true
			report.stacks[payload.stack_id] = report.stacks.get(payload.stack_id, 0) + payload.amount
		LootPayload.Kind.GEAR:
			if _free_slots <= 0:
				report.overflow_count += 1
				return
			_free_slots -= 1
			report.gear.append(payload.item)


# --- Kill model ------------------------------------------------------------------------

## Kills per minute of continuous hunting (before the offline rate): time to kill the
## level-appropriate Zone 1 monster at the character's real damage, plus travel.
func _kills_per_minute() -> float:
	var dps: float = maxf(_estimate_dps(), 0.1)
	var kill_time: float = float(_enemy.max_hp) / dps + TRAVEL_SECONDS
	return minf(60.0 / kill_time, MAX_KILLS_PER_MINUTE)


func _estimate_dps() -> float:
	var stats: DerivedStats = _combat.stats
	var class_def: ClassJobDef = _combat.class_def
	var basic: SkillDef = class_def.basic_skill
	var damage_type: StringName = StatIds.MAGICAL if class_def.primary_damage_stat == StatIds.INT else StatIds.PHYSICAL
	var coeff: float = basic.damage_coeff if basic.damage_coeff > 0.0 else 1.0
	var interval: float = maxf(0.25, CombatCalculator.scale_action_time(maxf(basic.lock_duration, 0.3), stats.attack_speed))
	var crit: float = clampf(stats.crit_chance, 0.0, 1.0)
	var mega: float = clampf(stats.crit_chance - 1.0, 0.0, 1.0)
	var crit_mult: float = stats.crit_damage * (1.0 - mega) + (stats.crit_damage + CombatCalculator.MEGA_CRIT_BONUS) * mega
	var expected: float = (1.0 - crit) + crit * crit_mult
	var hit: float = stats.base_attack * coeff * stats.get_damage_mult(damage_type) * expected
	return hit / interval * SKILL_DPS_FACTOR
