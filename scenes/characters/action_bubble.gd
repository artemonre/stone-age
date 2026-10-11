class_name ActionBubble
extends Node2D
## A thought bubble showing what a character is doing, with a progress bar.
## The origin is the bubble's bottom centre.

const BUBBLE := preload("res://art/placeholder/bubble.png")
const BAR_BACK := Color(0.23, 0.23, 0.23)
const BAR_FILL := Color(0.35, 0.65, 0.25)
const BAR_WIDTH := 14

var icon: Texture2D:
	set(value):
		icon = value
		queue_redraw()
## A thought without a progress bar (a need: thirst, hunger...).
var show_bar := true:
	set(value):
		show_bar = value
		queue_redraw()
var progress := 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	draw_texture(BUBBLE, Vector2(-10, -20))
	if icon:
		draw_texture(icon, Vector2(-5, -17))
	if show_bar:
		draw_rect(Rect2(-7, -6, BAR_WIDTH, 1), BAR_BACK)
		draw_rect(Rect2(-7, -6, roundf(BAR_WIDTH * progress), 1), BAR_FILL)
