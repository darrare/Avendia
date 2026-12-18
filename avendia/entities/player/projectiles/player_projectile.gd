class_name PlayerProjectile
extends Area2D
## Straight-line player projectile with optional vertical homing. It carries no
## damage itself: it reports impacts and the owning SkillBehavior resolves the hit.

signal impacted(projectile: PlayerProjectile, hurtbox: Hurtbox)

var direction: float = 1.0
var speed: float = 1300.0
var max_distance: float = 500.0
var homing_target: Hurtbox = null
## Cast that fired this projectile (stamped onto its hits).
var cast_id: int = 0
## Maximum vertical deviation from the launch height while homing (px).
var max_curve: float = 0.0
## Vertical px travelled per horizontal px when not homing (angled shots).
var slope: float = 0.0

var _origin_y: float = 0.0
var _travelled: float = 0.0
var _started: bool = false
var _done: bool = false

@onready var visuals: Node2D = $Visuals


func configure(launch_direction: float, new_speed: float, new_max_distance: float, target: Hurtbox = null, curve: float = 0.0, new_slope: float = 0.0) -> void:
	slope = new_slope
	direction = signf(launch_direction) if launch_direction != 0.0 else 1.0
	speed = new_speed
	max_distance = new_max_distance
	homing_target = target
	max_curve = curve


func _ready() -> void:
	visuals.scale.x = direction
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if not _started:
		_started = true
		_origin_y = global_position.y
	var step: float = speed * delta
	global_position.x += direction * step
	_travelled += step
	if homing_target != null and is_instance_valid(homing_target) and homing_target.is_active():
		var desired_y: float = clampf(homing_target.get_center().y, _origin_y - max_curve, _origin_y + max_curve)
		global_position.y = move_toward(global_position.y, desired_y, step * 0.6)
	elif slope != 0.0:
		global_position.y += slope * step
	if _travelled >= max_distance:
		_impact(null)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox != null and hurtbox.is_active():
		_impact(hurtbox)


func _on_body_entered(_body: Node2D) -> void:
	_impact(null)


func _impact(hurtbox: Hurtbox) -> void:
	if _done:
		return
	_done = true
	impacted.emit(self, hurtbox)
	queue_free()
