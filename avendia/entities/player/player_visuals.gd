class_name PlayerVisuals
extends Node2D
## Graybox presentation for the Player. Gameplay code only calls the public
## methods below, so this node can be replaced by a sprite rig later.

@onready var rig: Node2D = $Rig
@onready var eye: Polygon2D = $Rig/Eye
@onready var weapon_pivot: Node2D = $Rig/WeaponPivot
@onready var swing_arc: Polygon2D = $Rig/SwingArc
@onready var cast_flash: Polygon2D = $Rig/CastFlash
@onready var air_jump_puff: Polygon2D = $AirJumpPuff
@onready var tunic: Polygon2D = $Rig/Tunic
@onready var blade: Polygon2D = $Rig/WeaponPivot/Blade
@onready var hilt: Polygon2D = $Rig/WeaponPivot/Hilt
@onready var staff: Polygon2D = $Rig/WeaponPivot/Staff

const WEAPON_REST_ANGLE: float = deg_to_rad(-35.0)

var _facing: float = 1.0
var _state: StringName = &"Idle"
var _squash: Vector2 = Vector2.ONE
var _time: float = 0.0
var _climb_moving: bool = false
var _attack_tween: Tween
var _puff_tween: Tween
var _flash_tween: Tween
var _spin_time_left: float = 0.0


func _ready() -> void:
	swing_arc.visible = false
	cast_flash.visible = false
	air_jump_puff.visible = false
	weapon_pivot.rotation = WEAPON_REST_ANGLE


## Class look: tunic colour and sword (Warrior) vs staff (Mage).
func apply_class_style(body_color: Color, use_staff: bool) -> void:
	tunic.color = body_color
	blade.visible = not use_staff
	hilt.visible = not use_staff
	staff.visible = use_staff


func play_hurt() -> void:
	_flash(Color(2.0, 0.6, 0.6))
	_squash = Vector2(1.15, 0.88)


## Iron Tempest: weapon whirls around the body for the channel duration.
func play_spin(duration: float) -> void:
	_spin_time_left = duration


func play_dash() -> void:
	_squash = Vector2(1.35, 0.8)
	_flash(Color(1.6, 1.6, 1.8))


func play_shout(color: Color) -> void:
	_squash = Vector2(1.2, 1.2)
	_flash(Color(color.r * 2.0, color.g * 2.0, color.b * 2.0))


func _flash(color: Color) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	rig.modulate = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(rig, "modulate", Color.WHITE, 0.2)


func set_facing(direction: float) -> void:
	_facing = signf(direction) if direction != 0.0 else _facing


func play_state(state_name: StringName) -> void:
	var previous: StringName = _state
	_state = state_name
	eye.visible = state_name != &"Climb"
	match state_name:
		&"Jump":
			_squash = Vector2(0.82, 1.2)
		&"Idle", &"Run":
			if previous == &"Fall" or previous == &"Jump":
				_squash = Vector2(1.22, 0.8)
		&"Climb":
			_squash = Vector2.ONE


func set_climb_motion(moving: bool) -> void:
	_climb_moving = moving


func play_attack(is_melee: bool, duration: float) -> void:
	if _attack_tween != null and _attack_tween.is_valid():
		_attack_tween.kill()
	_attack_tween = create_tween()
	if is_melee:
		swing_arc.visible = true
		swing_arc.modulate.a = 0.9
		weapon_pivot.rotation = deg_to_rad(-120.0)
		_attack_tween.tween_property(weapon_pivot, "rotation", deg_to_rad(70.0), duration * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_attack_tween.parallel().tween_property(swing_arc, "modulate:a", 0.0, duration * 0.6)
		_attack_tween.tween_property(weapon_pivot, "rotation", WEAPON_REST_ANGLE, duration * 0.4)
		_attack_tween.tween_callback(_hide_attack_fx)
	else:
		cast_flash.visible = true
		cast_flash.scale = Vector2(0.4, 0.4)
		cast_flash.modulate.a = 1.0
		weapon_pivot.rotation = deg_to_rad(-80.0)
		_attack_tween.tween_property(cast_flash, "scale", Vector2(1.3, 1.3), duration * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_attack_tween.parallel().tween_property(cast_flash, "modulate:a", 0.0, duration * 0.6)
		_attack_tween.tween_property(weapon_pivot, "rotation", WEAPON_REST_ANGLE, duration * 0.3)
		_attack_tween.tween_callback(_hide_attack_fx)


func play_air_jump(is_flash_jump: bool) -> void:
	_squash = Vector2(1.25, 0.8) if is_flash_jump else Vector2(0.75, 1.25)
	if _puff_tween != null and _puff_tween.is_valid():
		_puff_tween.kill()
	air_jump_puff.visible = true
	air_jump_puff.modulate.a = 0.85
	air_jump_puff.scale = Vector2(-_facing if is_flash_jump else 1.0, 1.0) * 0.6
	air_jump_puff.rotation = 0.0 if not is_flash_jump else deg_to_rad(90.0) * _facing
	air_jump_puff.top_level = true
	air_jump_puff.global_position = global_position + Vector2(-_facing * 30.0 if is_flash_jump else 0.0, -10.0)
	_puff_tween = create_tween()
	_puff_tween.set_parallel(true)
	_puff_tween.tween_property(air_jump_puff, "scale", air_jump_puff.scale * 2.0, 0.3)
	_puff_tween.tween_property(air_jump_puff, "modulate:a", 0.0, 0.3)
	_puff_tween.chain().tween_callback(air_jump_puff.hide)


func _hide_attack_fx() -> void:
	swing_arc.visible = false
	cast_flash.visible = false


func _process(delta: float) -> void:
	_time += delta
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
	var bob: float = 0.0
	var lean: float = 0.0
	match _state:
		&"Idle":
			bob = sin(_time * 3.0) * 1.5
		&"Run":
			bob = -absf(sin(_time * 16.0)) * 6.0
			lean = deg_to_rad(6.0)
		&"Climb":
			if _climb_moving:
				bob = sin(_time * 14.0) * 3.0
	if _spin_time_left > 0.0:
		_spin_time_left -= delta
		weapon_pivot.rotation += delta * TAU * 3.0
		if _spin_time_left <= 0.0:
			weapon_pivot.rotation = WEAPON_REST_ANGLE
	rig.scale = Vector2(_facing * _squash.x, _squash.y)
	rig.position.y = bob
	rig.rotation = lean * _facing
