class_name QuestArrow
extends Control
## An arrow at the screen's edge pointing to the hex a quest step is about, when that hex is
## off-screen (docs/design/tutorial.md#how-a-step-looks).

var _size := 12.0


func setup(hud: Hud) -> void:
	_size = hud.px(12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## Points at a screen position: hidden when it is on screen (inside the margin).
func point_to(target: Vector2) -> void:
	var rect := get_viewport_rect().grow(-_size * 2.0)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or rect.has_point(target):
		hide()
		return
	var center := rect.get_center()
	var dir := (target - center).normalized()
	# Where the line from the centre to the target leaves the rect.
	var scale_x := INF if is_zero_approx(dir.x) else (rect.size.x / 2.0) / absf(dir.x)
	var scale_y := INF if is_zero_approx(dir.y) else (rect.size.y / 2.0) / absf(dir.y)
	position = center + dir * minf(scale_x, scale_y)
	rotation = dir.angle()
	show()
	queue_redraw()


func _draw() -> void:
	var s := _size
	var points := PackedVector2Array([Vector2(s, 0), Vector2(-s * 0.6, -s * 0.8), Vector2(-s * 0.6, s * 0.8)])
	draw_colored_polygon(points, Color(1.0, 0.85, 0.3, 0.95))
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.25, 0.15, 0.05), 2.0)
