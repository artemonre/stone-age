class_name ActionBubble
extends Node2D
## A thought bubble above a character showing what they are doing, with a progress bar.
## The origin is the bubble's bottom centre.

const BUBBLE := preload("res://art/placeholder/bubble.png")
const BAR_BACK := Color(0.23, 0.23, 0.23)
const BAR_FILL := Color(0.35, 0.65, 0.25)

var icon: Texture2D:
	set(value):
		icon = value
		queue_redraw()
var progress := 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	draw_texture(BUBBLE, Vector2(-8, -17))
	if icon:
		draw_texture(icon, Vector2(-5, -16))
	draw_rect(Rect2(-6, -5, 12, 1), BAR_BACK)
	draw_rect(Rect2(-6, -5, roundf(12 * progress), 1), BAR_FILL)
