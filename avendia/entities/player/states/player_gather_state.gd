class_name PlayerGatherState
extends PlayerState
## Harvesting a safe-platform GatherNode. One Interact press (manual, 100%) or the
## Auto-AI's press (75%) starts it and it repeats on its own until cancelled: Interact
## again, moving, jumping, casting a skill, leaving the node's range or the floor. Each
## finished tick pops the yield out of the node as physical drops that land at the
## player's feet and are collected like any other loot.

## Throw speed of harvested drops toward the harvester.
const POP_SPEED: float = 300.0
const POP_LIFT: float = 620.0

var _node: GatherNode
var _progress: float = 0.0
## Lifetime tick counter (Prospector's Instinct counts every 5th Gather Mode tick).
var _tick_index: int = 0


func enter(_previous_state: StringName) -> void:
	_node = player.find_gather_node()
	_progress = 0.0
	player.velocity = Vector2.ZERO
	player.gathering = true
	player.current_gather_node_id = _node.node_id if _node != null else &""
	# The AutoController records this as the character's last manual activity.
	player.gather_toggled.emit(true)
	if _node != null:
		player.set_facing(_node.global_position.x - player.global_position.x)


func exit() -> void:
	player.gathering = false
	player.gather_toggled.emit(false)
	if _node != null and is_instance_valid(_node):
		_node.set_harvest_progress(0.0)
	_node = null


func physics_update(delta: float) -> void:
	if _should_stop():
		_leave()
		return
	player.apply_gravity(delta)
	player.apply_ground_movement(delta, 0.0)
	player.move()
	if not player.is_on_floor():
		_leave()
		return
	var combat: PlayerCombatState = player.combat
	var tick_time: float = GatherTable.get_tick_time(_node.node_id, combat.stats, combat.efficiency)
	_progress += delta
	_node.set_harvest_progress(_progress / tick_time)
	if _progress >= tick_time:
		_progress -= tick_time
		_harvest()


func _should_stop() -> bool:
	if _node == null or not is_instance_valid(_node) or player.combat == null:
		return true
	if not _node.is_in_range(player.global_position):
		return true
	if player.input.is_just_pressed(&"interact") or player.get_input_x() != 0.0 or player.jump_buffer_timer > 0.0:
		return true
	for action: StringName in SkillController.SLOT_ACTIONS:
		if player.input.is_held(action):
			return true
	return false


func _harvest() -> void:
	_tick_index += 1
	var combat: PlayerCombatState = player.combat
	var legendary_double: bool = player.input.auto_active and combat.has_legendary(&"leg_univ_gather")
	var payloads: Array[LootPayload] = GatherTable.roll_tick(_node.node_id, combat.stats, _tick_index, legendary_double)
	var origin: Vector2 = _node.global_position + Vector2(0.0, -70.0)
	var toward_player: float = signf(player.global_position.x - _node.global_position.x)
	for payload: LootPayload in payloads:
		if payload.kind == LootPayload.Kind.STACK:
			AccountManager.report_progress(QuestObjectiveDef.GATHER, payload.stack_id, payload.amount)
		var launch: Vector2 = Vector2(toward_player * POP_SPEED * randf_range(0.2, 1.0) + randf_range(-60.0, 60.0), -POP_LIFT * randf_range(0.85, 1.15))
		GroundDrop.spawn(player.get_parent(), origin, payload, launch)
	_node.play_harvest()


func _leave() -> void:
	request(RUN if player.get_input_x() != 0.0 else (IDLE if player.is_on_floor() else FALL))
