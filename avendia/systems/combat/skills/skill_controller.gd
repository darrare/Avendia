class_name SkillController
extends Node
## Owns the controlled character's 5 skill slots (0 = basic, 1..4 = actives).
## Slot convention (default PC keys): 0 Basic (Shift), 1 Main attack (Ctrl),
## 2 Mobility (X), 3 and 4 Utility/Spender (A, D).
## Responsibilities:
## input polling, affordability, cooldowns, payment and channelled effects.
## Movement states ask it to cast; locking casts run inside PlayerAttackState.

signal skills_rebuilt
signal skill_cast(slot: int)

const SLOT_COUNT: int = 5
const SLOT_ACTIONS: Array[StringName] = [&"attack_basic", &"skill_1", &"skill_2", &"skill_3", &"skill_4"]
## Active skills take priority over a held basic attack.
const POLL_ORDER: Array[int] = [1, 2, 3, 4, 0]

var player: Player
var _behaviors: Array[SkillBehavior] = []
var _channels: Array[SkillBehavior] = []
var _queued_slot: int = -1


func _ready() -> void:
	player = owner as Player
	assert(player != null, "SkillController must live inside the Player scene.")
	player.character_changed.connect(_rebuild)


func _physics_process(delta: float) -> void:
	for i: int in range(_channels.size() - 1, -1, -1):
		if _channels[i].tick_channel(delta):
			_channels.remove_at(i)


func _rebuild() -> void:
	_behaviors.clear()
	_channels.clear()
	_queued_slot = -1
	for slot: int in SLOT_COUNT:
		var skill: SkillDef = player.class_def.get_skill_for_slot(slot)
		_behaviors.append(SkillBehaviorFactory.create(skill, player) if skill != null else null)
	skills_rebuilt.emit()


# --- Queries (HUD / touch controls) ------------------------------------------

func get_skill(slot: int) -> SkillDef:
	if slot < 0 or slot >= _behaviors.size() or _behaviors[slot] == null:
		return null
	return _behaviors[slot].skill


func get_behavior(slot: int) -> SkillBehavior:
	if slot < 0 or slot >= _behaviors.size():
		return null
	return _behaviors[slot]


## resource_delta after skill-tree overrides (HUD cost labels).
func get_resource_delta(slot: int) -> float:
	var behavior: SkillBehavior = get_behavior(slot)
	return behavior.get_resource_delta() if behavior != null else 0.0


func get_max_charges(slot: int) -> int:
	var skill: SkillDef = get_skill(slot)
	return player.combat.get_max_charges(skill.id) if skill != null else 1


func get_charges(slot: int) -> int:
	var skill: SkillDef = get_skill(slot)
	return player.combat.get_charges(skill.id) if skill != null else 0


func get_cooldown_remaining(slot: int) -> float:
	var skill: SkillDef = get_skill(slot)
	return player.combat.get_cooldown_remaining(skill.id) if skill != null else 0.0


func get_cooldown_ratio(slot: int) -> float:
	var skill: SkillDef = get_skill(slot)
	return player.combat.get_cooldown_ratio(skill.id) if skill != null else 0.0


## Basic attacks are always affordable (Arcane Bolt falls back to a staff tap).
func is_affordable(slot: int) -> bool:
	var skill: SkillDef = get_skill(slot)
	if skill == null:
		return false
	return skill.is_basic or player.combat.can_afford(_behaviors[slot].get_cost())


func is_slot_ready(slot: int, on_floor: bool) -> bool:
	var skill: SkillDef = get_skill(slot)
	if skill == null or player.combat == null or not AccountManager.is_skill_slot_unlocked(slot):
		return false
	var behavior: SkillBehavior = _behaviors[slot]
	# A channel (e.g. Iron Tempest) can't be recast while it is still running;
	# with no cooldown, hold-to-repeat would otherwise re-trigger it every frame.
	if _channels.has(behavior):
		return false
	return player.combat.is_skill_ready(skill.id) and is_affordable(slot) and behavior.can_use(on_floor)


func is_channeling() -> bool:
	return not _channels.is_empty()


# --- Casting -------------------------------------------------------------------

## Polls held skill inputs (hold-to-repeat). Instant skills fire immediately and
## return false; a locking skill is queued and returns true so the caller enters
## the Attack state, which then calls begin_queued_cast().
func try_cast_from_input(on_floor: bool, instant_only: bool = false) -> bool:
	for slot: int in POLL_ORDER:
		if not player.input.is_held(SLOT_ACTIONS[slot]) or not is_slot_ready(slot, on_floor):
			continue
		var behavior: SkillBehavior = _behaviors[slot]
		if behavior.is_instant():
			_cast(slot, true)
			return false
		if instant_only:
			continue
		_queued_slot = slot
		return true
	return false


func begin_queued_cast() -> SkillBehavior:
	if _queued_slot < 0:
		return null
	var slot: int = _queued_slot
	_queued_slot = -1
	return _cast(slot, false)


func _cast(slot: int, instant: bool) -> SkillBehavior:
	var behavior: SkillBehavior = _behaviors[slot]
	var skill: SkillDef = behavior.skill
	var combat: PlayerCombatState = player.combat
	var paid: bool = true
	var resource_delta: float = behavior.get_resource_delta()
	combat.on_cast_starting(skill, slot, maxf(0.0, -resource_delta))
	if resource_delta < 0.0:
		paid = combat.try_spend(-resource_delta)
		if paid:
			combat.on_cast_paid()
	elif resource_delta > 0.0 and skill.get_param(&"gain_on_hit", 0.0) <= 0.0:
		combat.gain_resource(resource_delta)
	combat.start_cooldown(skill.id, skill.cooldown)
	if instant:
		behavior.execute_instant(paid)
		if behavior.is_channeling() and not _channels.has(behavior):
			_channels.append(behavior)
	else:
		behavior.begin(paid)
	skill_cast.emit(slot)
	return behavior
