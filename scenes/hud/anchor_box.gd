class_name AnchorBox
extends Container
## Lays out its children next to a point on screen (a cell, a button): at their own minimum
## size, below the anchor (or above it if there is no room below), centred on it or lined up
## with its right edge, and always inside this box. Being a container, it lays them out again
## whenever their content changes size (wrapped text, a longer list).

enum Align { CENTER, END }

## The rect to stand next to, in global (screen) coordinates.
var anchor_rect := Rect2():
	set(value):
		anchor_rect = value
		queue_sort()
var align := Align.CENTER
## Space between the anchor and the child, in pixels.
var gap := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var anchor := Rect2(anchor_rect.position - global_position, anchor_rect.size)
	for child in get_children():
		if not (child is Control) or not child.visible or (child as Control).top_level:
			continue
		var want := (child as Control).get_combined_minimum_size()
		var w := minf(want.x, size.x)
		var h := minf(want.y, size.y)
		var x := anchor.get_center().x - w / 2.0 if align == Align.CENTER else anchor.end.x - w
		var y := anchor.end.y + gap
		if y + h > size.y:
			y = anchor.position.y - gap - h
		x = clampf(x, 0.0, size.x - w)
		y = clampf(y, 0.0, size.y - h)
		fit_child_in_rect(child, Rect2(Vector2(x, y).round(), Vector2(w, h)))
