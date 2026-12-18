class_name FloatingNumber
extends Node2D
## World-space floating damage number. Shows only the amount; the crit tier is
## conveyed by colour and size (normal gold, crit orange-red, mega-crit purple).
## Purely presentational: built from Labels at runtime, frees itself when done.

## Tuning (all relative to where the number spawns):
## RISE_DISTANCE: pixels the number drifts upward over its whole life.
## LIFETIME:      seconds from spawn until it is gone (rise + fade both end here).
## FADE_DELAY:    seconds it stays fully opaque before fading out (clamped to LIFETIME).
const RISE_DISTANCE: float = 100.0
const LIFETIME: float = 1.2
const FADE_DELAY: float = .75

var _hit: HitData
var _incoming: bool = false
var _motion: Tween
## Parent-space y the number rises to (spawn y - RISE_DISTANCE unless a stack overrides it).
var rise_target_y: float = 0.0


## incoming = damage taken by the player (red), otherwise damage dealt.
static func spawn(parent: Node, world_position: Vector2, hit: HitData, incoming: bool = false) -> FloatingNumber:
	var number: FloatingNumber = FloatingNumber.new()
	number._hit = hit
	number._incoming = incoming
	number.z_index = 100
	# Position must be set before add_child: _ready() (which builds the tween) runs
	# inside add_child, and the rise is relative to the spawn point.
	number.position = world_position
	parent.add_child(number)
	number.global_position = world_position
	return number


func _ready() -> void:
	var font_size: int = 44
	var color: Color = Color(1.0, 0.86, 0.55)
	var pop_scale: float = 1.0
	match _hit.crit_tier:
		HitData.CritTier.CRIT:
			font_size = 58
			color = Color(1.0, 0.38, 0.22)
			pop_scale = 1.6
		HitData.CritTier.MEGA_CRIT:
			font_size = 76
			color = Color(0.86, 0.42, 1.0)
			pop_scale = 2.0
	if _incoming:
		font_size = 46
		color = Color(1.0, 0.25, 0.3)
		pop_scale = 1.3

	_add_label(str(_hit.amount), font_size, color)

	scale = Vector2.ONE * pop_scale
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	restart_lifetime(position.y - RISE_DISTANCE)


## Restarts the rise (from the current position toward target_y) and the fade, at
## full opacity. DamageNumberStack uses it so a multi-hit group stays visible
## until its last hit, without each hit adding another RISE_DISTANCE of climb.
func restart_lifetime(target_y: float) -> void:
	rise_target_y = target_y
	if _motion != null and _motion.is_valid():
		_motion.kill()
	modulate.a = 1.0
	_motion = create_tween()
	_motion.set_parallel(true)
	_motion.tween_property(self, "position:y", target_y, LIFETIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var fade_delay: float = clampf(FADE_DELAY, 0.0, LIFETIME)
	_motion.tween_property(self, "modulate:a", 0.0, maxf(LIFETIME - fade_delay, 0.01)).set_delay(fade_delay)
	_motion.chain().tween_callback(queue_free)


func _add_label(text: String, font_size: int, color: Color) -> void:
	var settings: LabelSettings = LabelSettings.new()
	settings.font_size = font_size
	settings.font_color = color
	settings.outline_size = maxi(6, int(float(font_size) / 6.0))
	settings.outline_color = Color(0.08, 0.05, 0.12)
	var label: Label = Label.new()
	label.text = text
	label.label_settings = settings
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(480.0, float(font_size) * 1.4)
	label.position = Vector2(-240.0, -label.size.y * 0.5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
