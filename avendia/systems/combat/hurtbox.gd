class_name Hurtbox
extends Area2D
## Damage receiver. Owners connect to hit_received; hitters call receive_hit().

signal hit_received(hit: HitData)

## Enemy hurtboxes join this group so the Auto-AI can find targets.
const ENEMY_GROUP: StringName = &"enemy_hurtboxes"

## Bosses ignore crowd control such as Vortex Blade pulls.
@export var is_boss: bool = false
## Owner's current HP fraction (0..1), kept up to date by the owner so attackers
## can read it (e.g. the First Strike >80% HP threshold).
var health_ratio: float = 1.0


## Crowd-control state read by attackers (Shatter Frost: bonus Crit Damage vs. Chilled / Frozen).
var _chilled_until_msec: int = 0
var _frozen_until_msec: int = 0


func receive_hit(hit: HitData) -> void:
	var now: int = Time.get_ticks_msec()
	if hit.freeze_duration > 0.0:
		_frozen_until_msec = maxi(_frozen_until_msec, now + roundi(hit.freeze_duration * 1000.0))
	if hit.slow_duration > 0.0:
		_chilled_until_msec = maxi(_chilled_until_msec, now + roundi(hit.slow_duration * 1000.0))
	hit_received.emit(hit)


func is_frozen() -> bool:
	return Time.get_ticks_msec() < _frozen_until_msec


## Chilled (slowed) or Frozen.
func is_chilled() -> bool:
	return is_frozen() or Time.get_ticks_msec() < _chilled_until_msec


func is_active() -> bool:
	return monitorable


## World-space centre of the first CollisionShape2D (homing / targeting point).
func get_center() -> Vector2:
	for child: Node in get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null:
			return shape.global_position
	return global_position
