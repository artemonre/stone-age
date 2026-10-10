extends Node2D
## Draws cliffs as rock walls along the hex edges between height levels, like the cliff
## lines of top-down games: the ground stays flat; the wall's face and shadow are on the
## low side. Placeholder art, drawn in code (docs/design/heights.md).

## Corners of a squashed flat-top hex (32x16), relative to its centre.
const HEX_CORNERS: Array[Vector2] = [
	Vector2(-16, 0), Vector2(-8, -8), Vector2(8, -8), Vector2(16, 0), Vector2(8, 8), Vector2(-8, 8),
]
const FACE := Color("6e675e")
const FACE_DARK := Color("4f4943")
const RIM := Color("b8b0a0")
const SHADOW := Color(0, 0, 0, 0.28)
## How far the wall's face reaches into the low side: more when the low side is in front.
const FACE_FRONT := 6.0
const FACE_SIDE := 4.0
const FACE_BACK := 2.0
const SHADOW_WIDTH := 5.0

## [[corner a, corner b, direction towards the low side]]
var _edges: Array = []


func build(world: World) -> void:
	_edges.clear()
	for edge: Dictionary in world.cliff_edges():
		var low := world.cell_to_position(edge.low)
		var high := world.cell_to_position(edge.high)
		var shared: Array[Vector2] = []
		for c in HEX_CORNERS:
			for d in HEX_CORNERS:
				if (high + c).distance_to(low + d) < 1.5:
					shared.append(high + c)
		if shared.size() == 2:
			var mid := (shared[0] + shared[1]) / 2.0
			_edges.append([shared[0], shared[1], (low - mid).normalized()])
	queue_redraw()


func _draw() -> void:
	for e: Array in _edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var n: Vector2 = e[2]
		var depth := FACE_FRONT if n.y > 0.3 else (FACE_SIDE if n.y > -0.3 else FACE_BACK)
		draw_colored_polygon(PackedVector2Array([
			a + n * depth, b + n * depth, b + n * (depth + SHADOW_WIDTH), a + n * (depth + SHADOW_WIDTH),
		]), SHADOW)
		draw_colored_polygon(PackedVector2Array([a, b, b + n * depth, a + n * depth]), FACE)
		# Vertical cracks give the rock face some texture.
		var steps := int(a.distance_to(b) / 3.0)
		for i in range(1, steps):
			var p := a.lerp(b, float(i) / steps).round()
			var length := depth * (0.5 if i % 2 == 0 else 0.9)
			draw_line(p, p + n * length, FACE_DARK, 1.0)
		draw_line(a.round(), b.round(), RIM, 1.0)
