class_name DamageNumberStack
extends RefCounted
## Per-target spawner for floating damage numbers.
## - Single hits (or a new cast) always spawn at the target's anchor point.
## - Further hits of one multi-hit cast (same HitData.cast_id, stack_numbers on)
##   spawn one row above the group's first number, wherever it has drifted to,
##   and restart the lifetime of every number in the group, so the whole stack
##   fades together after the last hit. The group still only rises RISE_DISTANCE
##   in total, measured from where its first number spawned.

const ROW_SPACING: float = 40.0
const MAX_ROWS: int = 8

var _cast_id: int = 0
var _group: Array[FloatingNumber] = []


func spawn(parent: Node, anchor: Vector2, hit: HitData) -> FloatingNumber:
	_prune_group()
	var continues_group: bool = hit.stack_numbers and hit.cast_id != 0 and hit.cast_id == _cast_id and not _group.is_empty()
	_cast_id = hit.cast_id
	if not continues_group:
		_group.clear()
		var leader: FloatingNumber = FloatingNumber.spawn(parent, anchor, hit)
		_group.append(leader)
		return leader
	# Every member keeps its row offset from the first number, and all of them ease
	# toward the first number's original target with the same timing: lockstep.
	var first: FloatingNumber = _group[0]
	var first_target: float = first.rise_target_y
	for member: FloatingNumber in _group:
		member.restart_lifetime(first_target + (member.position.y - first.position.y))
	var row: int = mini(_group.size(), MAX_ROWS - 1)
	var offset_y: float = -ROW_SPACING * float(row)
	var number: FloatingNumber = FloatingNumber.spawn(parent, first.global_position + Vector2(0.0, offset_y), hit)
	number.restart_lifetime(first_target + offset_y)
	_group.append(number)
	return number


func _prune_group() -> void:
	# The group's first number expired: the stack has nothing left to sit on.
	if not _group.is_empty() and not is_instance_valid(_group[0]):
		_group.clear()
		return
	var alive: Array[FloatingNumber] = []
	for number: FloatingNumber in _group:
		if is_instance_valid(number):
			alive.append(number)
	_group = alive
