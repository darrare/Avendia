class_name TutorialDirector
extends Node
## Watches play and queues each contextual tip (TutorialRules) the first time it applies.
## Seen tips are stored on the account, so the whole roster sees each tip once.

const POLL_SECONDS: float = 0.5
const GATHER_NODE_RANGE: float = 420.0

var _player: Player
var _popup: TutorialPopup
var _timer: float = 0.0
var _auto_seen_unlocked: bool = false


func bind(player: Player, popup: TutorialPopup) -> void:
	_player = player
	_popup = popup
	_popup.tip_shown.connect(_on_tip_shown)


## Shows `tip_id` once per account.
func trigger(tip_id: StringName) -> void:
	if _popup == null or AccountManager.data.quest_store.has_seen_tutorial(tip_id):
		return
	_popup.queue_tip(tip_id)


func on_map_entered(map: MapDef) -> void:
	if map.id == MapCatalog.ZONE_0_FIRST_MAP_ID:
		trigger(&"talk_npc")
	if map.is_town:
		trigger(&"town_arrive")
	elif not map.connected_map_ids.is_empty():
		trigger(&"first_portal")


func _on_tip_shown(tip_id: StringName) -> void:
	AccountManager.data.quest_store.mark_tutorial_seen(tip_id)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _player == null or _player.character == null or _player.controls_locked:
		return
	_timer = POLL_SECONDS
	var account: AccountData = AccountManager.data
	if not account.bag.gear.is_empty() and AccountManager.has_flag(UnlockFlags.BAG):
		trigger(&"gear_drop")
	if not account.active_quest_log.pinned.is_empty():
		trigger(&"quest_tracker")
	if AccountManager.has_flag(UnlockFlags.BAG):
		for stack_id: StringName in account.bag.stacks:
			if ItemCatalog.is_potion(stack_id) and account.bag.get_stack_count(stack_id) > 0:
				trigger(&"first_potion")
		if not account.material_storage.counts.is_empty():
			trigger(&"first_material")
	if AccountManager.has_flag(UnlockFlags.SKILL_TREE) and _player.character.get_unspent_skill_points() > 0:
		trigger(&"skill_point")
	if AccountManager.has_flag(UnlockFlags.AUTO_MODE) and not _auto_seen_unlocked:
		_auto_seen_unlocked = true
		trigger(&"auto_unlocked")
	for node: Node in get_tree().get_nodes_in_group(GatherNode.GROUP):
		if _player.global_position.distance_to((node as Node2D).global_position) < GATHER_NODE_RANGE:
			trigger(&"gather_node")
			break
