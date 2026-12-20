class_name Hurtbox
extends Area2D
## Damage receiver. Owners connect to hit_received; hitters call receive_hit().

signal hit_received(hit: HitData)

## Enemy hurtboxes join this group so the Auto-AI can find targets.
const ENEMY_GROUP: StringName = &"enemy_hurtboxes"

## Bosses ignore crowd control such as Vortex Blade pulls.
@export var is_boss: bool = false
## Owner's current HP fraction (0..1), kept up to date by the owner so attackers
## can read it (e.g. Guillotine's execute threshold).
var health_ratio: float = 1.0


func receive_hit(hit: HitData) -> void:
	hit_received.emit(hit)


func is_active() -> bool:
	return monitorable


## World-space centre of the first CollisionShape2D (homing / targeting point).
func get_center() -> Vector2:
	for child: Node in get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null:
			return shape.global_position
	return global_position
