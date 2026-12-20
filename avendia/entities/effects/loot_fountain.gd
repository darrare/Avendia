class_name LootFountain
extends Node2D
## Physical offline-gains burst: throws every item of an OfflineReport high above the
## player in waves, so a long AFK reads as a shower of loot. The drops are real
## GroundDrops (fountain mode): they hop out around the player's feet, land, and
## sit there until walked over (or inside the pickup radius). Frees itself after
## the last wave.

const WAVE_SIZE: int = 6
const WAVE_INTERVAL: float = 0.12
const LAUNCH_UP_MIN: float = 450.0
const LAUNCH_UP_MAX: float = 650.0
## Sideways launch speed: a drop lands roughly +/-200 px from the player at most.
const LAUNCH_SIDE_MIN: float = 60.0
const LAUNCH_SIDE_MAX: float = 260.0
const ORIGIN_OFFSET: Vector2 = Vector2(0.0, -40.0)

var _payloads: Array[LootPayload] = []
var _target: Node2D
var _cursor: int = 0
var _timer: float = 0.0
var _visuals: Node2D


## Starts a fountain at `target` (the controlled player). It follows the target's
## position wave by wave, so walking away mid-burst doesn't strand the loot.
static func spawn(parent: Node, target: Node2D, payloads: Array[LootPayload]) -> LootFountain:
	var fountain: LootFountain = LootFountain.new()
	fountain._payloads = payloads
	fountain._target = target
	parent.add_child(fountain)
	fountain.global_position = target.global_position + ORIGIN_OFFSET
	return fountain


func _ready() -> void:
	z_index = 40
	_visuals = Node2D.new()
	_visuals.name = &"Visuals"
	add_child(_visuals)


func _process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		queue_free()
		return
	global_position = _target.global_position + ORIGIN_OFFSET
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = WAVE_INTERVAL
	if _cursor >= _payloads.size():
		queue_free()
		return
	var wave_end: int = mini(_cursor + WAVE_SIZE, _payloads.size())
	var count: int = wave_end - _cursor
	for i: int in count:
		var side: float = -1.0 if (_cursor + i) % 2 == 0 else 1.0
		var launch: Vector2 = Vector2(side * randf_range(LAUNCH_SIDE_MIN, LAUNCH_SIDE_MAX), -randf_range(LAUNCH_UP_MIN, LAUNCH_UP_MAX))
		GroundDrop.spawn(get_parent(), global_position, _payloads[_cursor + i], launch, true)
	_cursor = wave_end
	_sparkle()


## One expanding golden ring per wave (graybox VFX, isolated under Visuals).
func _sparkle() -> void:
	var ring: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in 12:
		var angle: float = TAU * float(step) / 12.0
		points.append(Vector2(cos(angle), sin(angle)) * (24.0 if step % 2 == 0 else 14.0))
	ring.polygon = points
	ring.color = Color(1.0, 0.88, 0.35, 0.8)
	ring.scale = Vector2(0.4, 0.4)
	_visuals.add_child(ring)
	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(2.4, 2.4), 0.4).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.4)
	tween.chain().tween_callback(ring.queue_free)
