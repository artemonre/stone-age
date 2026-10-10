class_name BodyFigure
extends Control
## The body drawn in the character window, with a mark where each injury is.

const FIGURE := preload("res://art/placeholder/figure.png")
## Where injuries show, in figure pixels.
const SPOTS := {
	"head": Vector2(10, 4),
	"body": Vector2(10, 14),
	"left arm": Vector2(3.5, 14),
	"right arm": Vector2(16.5, 14),
	"left leg": Vector2(7, 29),
	"right leg": Vector2(13, 29),
}
const MARK_COLORS := {
	"wound": Color(0.85, 0.2, 0.2),
	"deep_wound": Color(0.55, 0.05, 0.05),
	"fracture_arm": Color(0.25, 0.25, 0.25),
	"fracture_leg": Color(0.25, 0.25, 0.25),
}

## Whole-number pixel scale, so the figure stays sharp.
var pixel_scale := 4:
	set(value):
		pixel_scale = value
		custom_minimum_size = FIGURE.get_size() * value
		queue_redraw()
## [{type, location}]
var conditions: Array = []:
	set(value):
		conditions = value
		queue_redraw()


func _draw() -> void:
	var origin := ((size - FIGURE.get_size() * pixel_scale) / 2.0).round()
	draw_texture_rect(FIGURE, Rect2(origin, FIGURE.get_size() * pixel_scale), false)
	for c: Dictionary in conditions:
		if not SPOTS.has(c.location) or not MARK_COLORS.has(c.type):
			continue
		var at: Vector2 = origin + (SPOTS[c.location] - Vector2(1.5, 1.5)) * pixel_scale
		draw_rect(Rect2(at.round(), Vector2(3, 3) * pixel_scale), MARK_COLORS[c.type])
