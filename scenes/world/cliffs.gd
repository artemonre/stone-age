extends Node2D
## Draws the sides of cliff hexes: the rock tile itself comes from the tile set; this adds a
## dark face and a shadow towards the lower neighbours, and a light rim where the cliff
## meets the plateau on top. Placeholder art, drawn in code (docs/design/heights.md).

## Corners of a squashed flat-top hex (32x16), relative to its centre.
const HEX_CORNERS: Array[Vector2] = [
	Vector2(-16, 0), Vector2(-8, -8), Vector2(8, -8), Vector2(16, 0), Vector2(8, 8), Vector2(-8, 8),
]
const FACE := Color("4f4943")
const CRACK := Color("3a3632")
const RIM := Color("c8c0b0")
const SHADOW := Color(0, 0, 0, 0.3)
## How deep the dark face reaches into the cliff hex: more where the lower side is in front.
const FACE_FRONT := 7.0
const FACE_SIDE := 5.0
const FACE_BACK := 3.0
const SHADOW_WIDTH := 4.0

## [[corner a, corner b, direction out of the cliff hex, is face]]
var _edges: Array = []


func build(world: World) -> void:
	_edges.clear()
	for c: Dictionary in world.cliff_sides():
		var center := world.cell_to_position(c.cell)
		for side: Vector2i in c.face:
			_add_edge(world, center, side, true)
		for side: Vector2i in c.top:
			_add_edge(world, center, side, false)
	queue_redraw()


func _add_edge(world: World, center: Vector2, side: Vector2i, face: bool) -> void:
	var other := world.cell_to_position(side)
	var shared: Array[Vector2] = []
	for a in HEX_CORNERS:
		for b in HEX_CORNERS:
			if (center + a).distance_to(other + b) < 1.5:
				shared.append(center + a)
	if shared.size() == 2:
		var mid := (shared[0] + shared[1]) / 2.0
		_edges.append([shared[0], shared[1], (other - mid).normalized(), face])


func _draw() -> void:
	for e: Array in _edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var out: Vector2 = e[2]
		if not e[3]:
			draw_line(a.round(), b.round(), RIM, 1.0)
			continue
		var depth := FACE_FRONT if out.y > 0.3 else (FACE_SIDE if out.y > -0.3 else FACE_BACK)
		# The face sits inside the cliff hex along this edge; the shadow falls outside it.
		draw_colored_polygon(PackedVector2Array([a, b, b - out * depth, a - out * depth]), FACE)
		draw_colored_polygon(PackedVector2Array([a, b, b + out * SHADOW_WIDTH, a + out * SHADOW_WIDTH]), SHADOW)
		var steps := int(a.distance_to(b) / 3.0)
		for i in range(1, steps):
			var p := a.lerp(b, float(i) / steps).round()
			draw_line(p, p - out * depth * (0.5 if i % 2 == 0 else 0.9), CRACK, 1.0)
