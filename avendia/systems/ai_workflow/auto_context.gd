class_name AutoContext
extends RefCounted
## Snapshot of the world the Rule-Evaluator decides on: the character's HP and
## resource, the chosen target, nearby enemies, skill readiness and the gather node.

## Vertical distance (px, body centre to body centre) still counted as "same tier".
const SAME_TIER_DY: float = 120.0
## Feet-to-feet distance still counted as "standing on the same platform".
const SAME_PLATFORM_DY: float = 50.0
## A candidate's sticky bonus (px of score) so the AI doesn't flip-flop targets.
const STICKY_BONUS: float = 150.0
## Vertical distance counts this much more than horizontal when ranking targets
## (prefers enemies on the player's own tier).
const VERTICAL_WEIGHT: float = 3.0

var player: Player
var skills: SkillController
var hp_ratio: float = 1.0
var resource_ratio: float = 1.0
var target: Hurtbox
## Absolute horizontal distance and signed vertical offset (target - player) in px.
var target_dx: float = INF
var target_dy: float = 0.0
var target_health_ratio: float = 1.0
## The player stands on the floor at the target's feet level (same platform); attacks wait for this.
var target_on_same_platform: bool = false
var _grounded: bool = false
var enemy_centers: Array[Vector2] = []
var gather_node: GatherNode
var at_gather_node: bool = false
var _body_center: Vector2 = Vector2.ZERO


## `ignored_ids`: hurtbox instance ids to skip (unreachable targets).
## `sticky_*`: the previous choices, favoured while still valid. `lock_target`:
## keep `sticky_target` as the target (no re-ranking) while it is still valid.
static func build(new_player: Player, new_skills: SkillController, sticky_target: Hurtbox, ignored_ids: Array[int],
		gather_node_id: StringName, sticky_node: GatherNode, lock_target: bool = false) -> AutoContext:
	var ctx: AutoContext = AutoContext.new()
	ctx.player = new_player
	ctx.skills = new_skills
	ctx._body_center = new_player.get_body_center()
	ctx._grounded = new_player.is_on_floor() and not new_player.is_climbing
	var combat: PlayerCombatState = new_player.combat
	ctx.hp_ratio = float(combat.current_hp) / float(maxi(combat.stats.max_hp, 1))
	ctx.resource_ratio = combat.current_resource / maxf(combat.get_max_resource(), 1.0)
	ctx._scan_enemies(sticky_target, ignored_ids, lock_target)
	ctx._pick_gather_node(gather_node_id, sticky_node)
	return ctx


func has_target() -> bool:
	return target != null


func is_skill_ready(slot: int) -> bool:
	return skills.is_slot_ready(slot, player.is_on_floor())


## Target within `range_px` horizontally and on the same tier.
func target_in_reach(range_px: float) -> bool:
	return target != null and target_dx <= range_px and target_on_same_platform


func count_enemies_within(range_px: float) -> int:
	var total: int = 0
	for center: Vector2 in enemy_centers:
		if _grounded and absf(center.x - _body_center.x) <= range_px and absf(center.y - _body_center.y) <= SAME_TIER_DY:
			total += 1
	return total


func get_target_center() -> Vector2:
	return target.get_center() if target != null else _body_center


func _scan_enemies(sticky_target: Hurtbox, ignored_ids: Array[int], lock_target: bool) -> void:
	var best_score: float = INF
	for node: Node in player.get_tree().get_nodes_in_group(Hurtbox.ENEMY_GROUP):
		var hurtbox: Hurtbox = node as Hurtbox
		if hurtbox == null or not hurtbox.is_active() or ignored_ids.has(hurtbox.get_instance_id()):
			continue
		var center: Vector2 = hurtbox.get_center()
		enemy_centers.append(center)
		var score: float = absf(center.x - _body_center.x) + VERTICAL_WEIGHT * absf(center.y - _body_center.y)
		if hurtbox == sticky_target:
			score -= STICKY_BONUS
			if lock_target:
				score = -INF
		if score < best_score:
			best_score = score
			target = hurtbox
	if target != null:
		var target_center: Vector2 = target.get_center()
		target_dx = absf(target_center.x - _body_center.x)
		target_dy = target_center.y - _body_center.y
		target_health_ratio = target.health_ratio
		var feet_y: float = target.get_parent().global_position.y if target.get_parent() is Node2D else target_center.y
		target_on_same_platform = _grounded and absf(feet_y - player.global_position.y) <= SAME_PLATFORM_DY


func _pick_gather_node(wanted_id: StringName, sticky_node: GatherNode) -> void:
	var best_score: float = INF
	var any_match: bool = false
	if wanted_id != &"":
		for node: Node in player.get_tree().get_nodes_in_group(GatherNode.GROUP):
			var candidate: GatherNode = node as GatherNode
			if candidate != null and candidate.node_id == wanted_id:
				any_match = true
				break
	for node: Node in player.get_tree().get_nodes_in_group(GatherNode.GROUP):
		var candidate: GatherNode = node as GatherNode
		if candidate == null or (any_match and candidate.node_id != wanted_id):
			continue
		var offset: Vector2 = candidate.global_position - player.global_position
		var score: float = absf(offset.x) + VERTICAL_WEIGHT * absf(offset.y)
		if candidate == sticky_node:
			score -= STICKY_BONUS
		if score < best_score:
			best_score = score
			gather_node = candidate
	at_gather_node = gather_node != null and gather_node.is_in_range(player.global_position)
