class_name AutoController
extends Node
## Auto Mode (~75% efficiency): runs the character's Condition -> Action workflow
## and writes virtual input into PlayerInput, so the normal movement states, skills
## and gather state do the work exactly as for a human. Efficiency comes from two
## places: a 0.15 s reaction interval and EfficiencyRates.AUTO scaling damage and
## harvest speed (PlayerCombatState.efficiency).
##
## The Combat / Gather focus is the character's last MANUAL activity (casting a skill
## = Combat, harvesting a node = Gather): Auto and offline gains continue whatever
## you were doing. Auto play itself never changes the focus. The focus and the Auto
## on/off flag persist per character.

signal auto_mode_changed(active: bool)
signal focus_changed(focus: StringName)

## Seconds between rule evaluations (the AI's reaction time).
const DECISION_INTERVAL: float = 0.15
## An unreachable target is skipped for this long.
const IGNORE_SECONDS: float = 6.0
## The best target is re-picked at most this often (and never mid-ladder), so two
## mobs on different tiers can't make the AI flip-flop between them.
const RETARGET_INTERVAL: float = 1.0

var enabled: bool = false
var focus: StringName = AutoWorkflow.FOCUS_COMBAT

var _player: Player
var _skills: SkillController
var _navigator: AutoNavigator = AutoNavigator.new()
var _workflow: AutoWorkflow
var _action: AutoAction = AutoAction.new()
var _rule: AutoRule
var _decision_timer: float = 0.0
var _retarget_timer: float = 0.0
var _sticky_target: Hurtbox
var _sticky_node: GatherNode
## Whole seconds of Auto Mode reported to the quest system (quest_z1_o3).
var _auto_second_carry: float = 0.0
## Hurtbox instance id -> expiry (seconds, Time.get_ticks_msec() / 1000).
var _ignored: Dictionary[int, float] = {}


func _ready() -> void:
	_player = owner as Player
	assert(_player != null, "AutoController must live inside the Player scene.")
	_skills = _player.get_node(^"SkillController") as SkillController
	_player.character_changed.connect(_on_character_changed)
	_skills.skill_cast.connect(_on_skill_cast)
	_player.gather_toggled.connect(_on_gather_toggled)


## Name of the rule currently driving the character (HUD / debugging).
func get_active_rule_label() -> String:
	return _rule.label if _rule != null else "Waiting"


func get_efficiency() -> float:
	return EfficiencyRates.AUTO if enabled else EfficiencyRates.MANUAL


func set_enabled(value: bool) -> void:
	if _player.character == null or enabled == value:
		return
	if value and not AccountManager.has_flag(UnlockFlags.AUTO_MODE):
		AccountManager.notify_blocked("Auto Mode unlocks when you accept \"Harmony with Nature\" from Keeper Wren")
		return
	if value and focus != AutoWorkflow.FOCUS_COMBAT:
		# Auto Mode is always auto-combat; gathering is started by clicking a node.
		focus = AutoWorkflow.FOCUS_COMBAT
		_player.character.last_activity_focus = AutoWorkflow.FOCUS_COMBAT
		_reload_workflow()
		focus_changed.emit(focus)
	enabled = value
	_player.character.auto_enabled = value
	_apply_mode()


func toggle_enabled() -> void:
	set_enabled(not enabled)


## Records the character's last manual activity (ignored while Auto is on, so
## auto play can never switch its own focus).
func record_activity(new_focus: StringName, node_id: StringName = &"") -> void:
	if enabled or _player.character == null:
		return
	var changed: bool = focus != new_focus
	if new_focus == AutoWorkflow.FOCUS_GATHER and GatherTable.is_valid(node_id) and _player.character.gather_node_id != node_id:
		_player.character.gather_node_id = node_id
		_sticky_node = null
		changed = true
	if focus != new_focus:
		focus = new_focus
		_player.character.last_activity_focus = new_focus
		_reload_workflow()
	if changed:
		focus_changed.emit(focus)


func get_gather_node_id() -> StringName:
	if _player.character == null or not GatherTable.is_valid(_player.character.gather_node_id):
		return GatherTable.DEFAULT_NODE
	return _player.character.gather_node_id


func _physics_process(delta: float) -> void:
	if not enabled or _player.combat == null:
		return
	_auto_second_carry += delta
	if _auto_second_carry >= 1.0:
		_auto_second_carry -= 1.0
		AccountManager.report_progress(QuestObjectiveDef.AUTO_SECONDS, &"", 1)
	_decision_timer -= delta
	if _decision_timer <= 0.0:
		_decision_timer = DECISION_INTERVAL
		_decide()
	_drive(delta)


# --- Decisions -----------------------------------------------------------------------

func _decide() -> void:
	if _player.character == null or _player.controls_locked:
		return
	_sanitize_refs()
	_prune_ignored()
	var ignored_ids: Array[int] = []
	ignored_ids.assign(_ignored.keys())
	# Gather Mode uses the chosen node; a custom workflow may still gather in Combat focus.
	var wanted_node: StringName = _player.character.gather_node_id
	if focus == AutoWorkflow.FOCUS_GATHER:
		wanted_node = get_gather_node_id()
	_retarget_timer -= DECISION_INTERVAL
	var sticky_valid: bool = _sticky_target != null and is_instance_valid(_sticky_target) and _sticky_target.is_active() \
			and not ignored_ids.has(_sticky_target.get_instance_id())
	# Keep the current target until the retarget timer fires; never swap it mid-ladder.
	var lock_target: bool = sticky_valid and (_player.is_climbing or _retarget_timer > 0.0)
	if not lock_target:
		_retarget_timer = RETARGET_INTERVAL
	# Validate right at the call: a typed parameter rejects any freed instance outright.
	var target_arg: Hurtbox = _sticky_target if (_sticky_target != null and is_instance_valid(_sticky_target)) else null
	var node_arg: GatherNode = _sticky_node if (_sticky_node != null and is_instance_valid(_sticky_node)) else null
	if _skills == null or not is_instance_valid(_skills):
		_skills = _player.get_node_or_null(^"SkillController") as SkillController
		if _skills == null:
			return
	var ctx: AutoContext = AutoContext.build(_player, _skills, target_arg, ignored_ids, wanted_node, node_arg, lock_target and target_arg != null)
	_sticky_target = ctx.target
	_sticky_node = ctx.gather_node
	_rule = RuleEvaluator.evaluate(_workflow, ctx)
	_action = _rule.action if _rule != null else AutoAction.make(AutoAction.WAIT)
	if _player.is_climbing and _action.type == AutoAction.USE_SKILL:
		# Nothing can be cast on a ladder: keep climbing toward the target instead.
		_action = AutoAction.make(AutoAction.APPROACH_TARGET, 0, 0.0)
	_release_inputs()
	match _action.type:
		AutoAction.USE_SKILL:
			if ctx.target != null:
				_player.set_facing(ctx.get_target_center().x - _player.get_body_center().x)
			_player.input.set_held(SkillController.SLOT_ACTIONS[_action.slot], true)
		AutoAction.GATHER:
			# One press starts toggle-gathering; re-press only if it got interrupted.
			if not _player.gathering:
				_player.input.press_once(&"interact")


## Drops references to targets that were freed (map travel, kills, despawns). Passing a
## freed instance into a typed parameter is an engine error, so this runs before any use.
func _sanitize_refs() -> void:
	if _sticky_target != null and not is_instance_valid(_sticky_target):
		_sticky_target = null
	if _sticky_node != null and not is_instance_valid(_sticky_node):
		_sticky_node = null
	for id: int in _ignored.keys():
		if not is_instance_id_valid(id):
			_ignored.erase(id)


## Forgets every target and starts looking again shortly (map entry / teleport / respawn).
func reset_targets() -> void:
	_sticky_target = null
	_sticky_node = null
	_ignored.clear()
	_retarget_timer = 0.0
	_navigator.reset_stuck()
	if _player != null and _player.input != null:
		_release_inputs()
	_decision_timer = 0.3


## Per-frame navigation toward the current goal (approach / walk to node).
func _drive(delta: float) -> void:
	_sanitize_refs()
	match _action.type:
		AutoAction.APPROACH_TARGET:
			if _sticky_target == null or not is_instance_valid(_sticky_target) or not _sticky_target.is_active():
				_sticky_target = null
				_decision_timer = 0.0
				return
			_update_lift()
			_navigator.step(_player, _sticky_target.get_center(), _action.range_px, delta)
			if _navigator.stuck or _navigator.unreachable:
				_navigator.reset_stuck()
				_ignored[_sticky_target.get_instance_id()] = _now() + IGNORE_SECONDS
				_sticky_target = null
				_decision_timer = 0.0
		AutoAction.MOVE_TO_GATHER_NODE:
			if _sticky_node == null or not is_instance_valid(_sticky_node):
				_sticky_node = null
				_decision_timer = 0.0
				return
			var stand: Vector2 = _sticky_node.get_stand_point()
			_update_lift()
			_navigator.step(_player, stand + Player.BODY_CENTER_OFFSET, 20.0, delta)
			if _navigator.stuck or _navigator.unreachable:
				# Auto-travel: no route found, so beam to the node's platform.
				_navigator.reset_stuck()
				_player.global_position = stand + Vector2(0.0, -2.0)
				_player.velocity = Vector2.ZERO
				_decision_timer = 0.0


func _update_lift() -> void:
	_navigator.configure_lift(_player)


func _release_inputs() -> void:
	_player.input.clear_virtual()


func _prune_ignored() -> void:
	var now: float = _now()
	for id: int in _ignored.keys():
		if _ignored[id] <= now:
			_ignored.erase(id)


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## Skills with a cooldown or cost would otherwise re-fire while still "held".
func _on_skill_cast(slot: int) -> void:
	if enabled:
		if slot != 0:
			_player.input.set_held(SkillController.SLOT_ACTIONS[slot], false)
	else:
		record_activity(AutoWorkflow.FOCUS_COMBAT)


func _on_gather_toggled(active: bool) -> void:
	if active:
		record_activity(AutoWorkflow.FOCUS_GATHER, _player.current_gather_node_id)


# --- State ---------------------------------------------------------------------------

func _on_character_changed() -> void:
	var character: CharacterData = _player.character
	# Auto Mode always starts off after a login or character switch.
	enabled = false
	character.auto_enabled = false
	focus = character.last_activity_focus
	_sticky_target = null
	_sticky_node = null
	_ignored.clear()
	_retarget_timer = 0.0
	_reload_workflow()
	_apply_mode()
	focus_changed.emit(focus)


func _reload_workflow() -> void:
	_workflow = AutoPresets.get_workflow_for(_player.character)


func _apply_mode() -> void:
	_player.input.auto_active = enabled
	_release_inputs()
	_navigator.reset_stuck()
	_decision_timer = 0.0
	_retarget_timer = 0.0
	if _player.combat != null:
		_player.combat.efficiency = get_efficiency()
	auto_mode_changed.emit(enabled)
