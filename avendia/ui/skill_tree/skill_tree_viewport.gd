class_name SkillTreeViewport
extends Control
## Clipped window onto a SkillTreeCanvas: click-and-drag pans, the mouse wheel zooms
## (up = in, down = out) around the cursor. Replaces the old ScrollContainer.

const MIN_ZOOM: float = 0.35
const MAX_ZOOM: float = 1.6
const ZOOM_STEP: float = 1.12
## How much of the canvas must stay inside the view when panning (px).
const KEEP_VISIBLE: float = 160.0

var _canvas: SkillTreeCanvas
var _zoom: float = 1.0
var _dragging: bool = false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_clamp_pan)


## Adopts the canvas as the pannable / zoomable content.
func set_canvas(canvas: SkillTreeCanvas) -> void:
	_canvas = canvas
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.pivot_offset = Vector2.ZERO
	add_child(_canvas)


## Resets to 1:1 at the top-left; called after the canvas is rebuilt for a tab.
func reset_view() -> void:
	if _canvas == null:
		return
	_zoom = 1.0
	_canvas.scale = Vector2.ONE
	_canvas.position = Vector2.ZERO
	_canvas.size = _canvas.custom_minimum_size
	_clamp_pan()


func _gui_input(event: InputEvent) -> void:
	if _canvas == null:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		match button.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if button.pressed:
					_zoom_at(button.position, ZOOM_STEP)
				accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					_zoom_at(button.position, 1.0 / ZOOM_STEP)
				accept_event()
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				_dragging = button.pressed
				accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		_canvas.position += motion.relative
		_clamp_pan()
		accept_event()


func _zoom_at(anchor: Vector2, factor: float) -> void:
	var new_zoom: float = clampf(_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(new_zoom, _zoom):
		return
	# Keep the canvas point under the cursor fixed while scaling.
	var canvas_point: Vector2 = (anchor - _canvas.position) / _zoom
	_zoom = new_zoom
	_canvas.scale = Vector2(_zoom, _zoom)
	_canvas.position = anchor - canvas_point * _zoom
	_clamp_pan()


func _clamp_pan() -> void:
	if _canvas == null:
		return
	var content: Vector2 = _canvas.size * _zoom
	var keep: Vector2 = Vector2(minf(KEEP_VISIBLE, content.x), minf(KEEP_VISIBLE, content.y))
	var low: Vector2 = keep - content
	var high: Vector2 = size - keep
	_canvas.position = Vector2(clampf(_canvas.position.x, low.x, maxf(low.x, high.x)), clampf(_canvas.position.y, low.y, maxf(low.y, high.y)))
