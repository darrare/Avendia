class_name TrainingDummyVisuals
extends Node2D
## Graybox presentation for TrainingDummy. Swap child shapes for sprites freely.

@onready var body: Node2D = $Body
@onready var health_fill: ColorRect = $HealthBar/Fill
@onready var health_bar: Node2D = $HealthBar
@onready var sack: Polygon2D = $Body/Sack
@onready var head: Polygon2D = $Body/Head

var _full_bar_width: float = 0.0
var _hit_tween: Tween
var _state_tween: Tween
var _chill_tween: Tween


func _ready() -> void:
	_full_bar_width = health_fill.size.x


func set_health_ratio(ratio: float) -> void:
	health_fill.size.x = _full_bar_width * clampf(ratio, 0.0, 1.0)


func play_hit(direction: float, is_crit: bool) -> void:
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	var lean: float = deg_to_rad(16.0 if is_crit else 9.0) * signf(direction)
	body.rotation = lean
	body.modulate = Color(2.2, 2.2, 2.2) if is_crit else Color(1.6, 1.6, 1.6)
	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(body, "rotation", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(body, "modulate", Color.WHITE, 0.15)


## Frost Ring slow feedback: icy tint that fades over the slow duration.
func play_chill(duration: float) -> void:
	if _chill_tween != null and _chill_tween.is_valid():
		_chill_tween.kill()
	var chill: Color = Color(0.6, 0.85, 1.4)
	sack.self_modulate = chill
	head.self_modulate = chill
	_chill_tween = create_tween()
	_chill_tween.set_parallel(true)
	_chill_tween.tween_property(sack, "self_modulate", Color.WHITE, duration).set_ease(Tween.EASE_IN)
	_chill_tween.tween_property(head, "self_modulate", Color.WHITE, duration).set_ease(Tween.EASE_IN)


func play_defeat() -> void:
	_restart_state_tween()
	health_bar.visible = false
	_state_tween.tween_property(self, "modulate:a", 0.15, 0.35)


func play_respawn() -> void:
	_restart_state_tween()
	health_bar.visible = true
	scale = Vector2(0.6, 0.6)
	_state_tween.set_parallel(true)
	_state_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_state_tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _restart_state_tween() -> void:
	if _state_tween != null and _state_tween.is_valid():
		_state_tween.kill()
	_state_tween = create_tween()
