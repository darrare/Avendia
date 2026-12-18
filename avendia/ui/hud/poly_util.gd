class_name PolyUtil
extends RefCounted
## Polygon builders for graybox UI shapes.


static func circle(radius: float, segments: int = 40) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		var angle: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


## Closed circular outline (Line2D avoids triangulating a ring polygon).
static func outline(radius: float, width: float, color: Color, segments: int = 40) -> Line2D:
	var line: Line2D = Line2D.new()
	line.points = circle(radius - width * 0.5, segments)
	line.closed = true
	line.width = width
	line.default_color = color
	return line


## Pie slice starting at 12 o'clock, sweeping clockwise by ratio (0..1) of a full turn.
static func pie(radius: float, ratio: float, segments: int = 40) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var steps: int = maxi(2, ceili(float(segments) * clampf(ratio, 0.0, 1.0)))
	for i: int in steps + 1:
		var angle: float = -PI * 0.5 + TAU * clampf(ratio, 0.0, 1.0) * float(i) / float(steps)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points
