extends Node2D
## Pixel art for cliff hexes, generated per hex from which of its sides look down
## (docs/design/heights.md). Light comes from the upper left, like the trees:
## - the top is rock with a few boulders;
## - a side whose lower neighbour is in front gets a rock wall hanging below the edge, with
##   vertical strata, a bright top edge, a dark foot and a shadow on the ground;
## - a side dropping away behind gets a dark edge;
## - the plateau on top gets the same rock, so the mountain reads as one raised mass, but
##   smoother and lighter (no boulders): you can walk there, not on the rough cliffs.
## Placeholder until real art; each picture is an image like the other sprites, so it stays sharp.

## The hex's six sides, numbered from the upper left clockwise, and the pixel offset of the
## neighbour across each one.
const SIDE_OFFSETS: Array[Vector2] = [
	Vector2(-24, -8), Vector2(0, -16), Vector2(24, -8), Vector2(24, 8), Vector2(0, 16), Vector2(-24, 8),
]
## How far the rock wall hangs below a front side.
const WALL := 8

const ROCK := Color("7d766c")
const ROCK_LIGHT := Color("9a9184")
const ROCK_DARK := Color("5e5850")
const BOULDER := Color("8a8276")
const BOULDER_LIGHT := Color("b3aa9b")
const BOULDER_DARK := Color("4f4943")
## Wall colours for the lower-left, bottom and lower-right sides (lit from the left).
const WALL_COLORS := {5: Color("8f877a"), 4: Color("766f65"), 3: Color("5c564e")}
const WALL_RIM := Color("c8c0b0")
const WALL_FOOT := Color("3f3a35")
const DROP := Color("3a3632")
const SHADOW := Color(0, 0, 0, 0.35)


func build(world: World) -> void:
	for child in get_children():
		child.queue_free()
	for c: Dictionary in world.cliff_sides():
		var center := world.cell_to_position(c.cell)
		var face := _sides(world, center, c.face)
		var top := _sides(world, center, c.top)
		var sprite := Sprite2D.new()
		sprite.texture = ImageTexture.create_from_image(_draw_cliff(face, top, hash(c.cell)))
		sprite.centered = false
		sprite.offset = Vector2(-16, -8)
		sprite.position = center
		add_child(sprite)
	var none: Array[int] = []
	for cell: Vector2i in world.plateau_cells():
		var sprite := Sprite2D.new()
		sprite.texture = ImageTexture.create_from_image(_draw_cliff(none, none, hash(cell), false))
		sprite.centered = false
		sprite.offset = Vector2(-16, -8)
		sprite.position = world.cell_to_position(cell)
		add_child(sprite)


## Which sides (0-5) face the given neighbours.
func _sides(world: World, center: Vector2, cells: Array[Vector2i]) -> Array[int]:
	var result: Array[int] = []
	for cell in cells:
		var offset := world.cell_to_position(cell) - center
		for i in SIDE_OFFSETS.size():
			if offset.distance_to(SIDE_OFFSETS[i]) < 2.0:
				result.append(i)
	return result


## The picture: 32 wide, the hex in the top 16 rows (centre at 16, 8), walls below.
func _draw_cliff(face: Array[int], top: Array[int], seed: int, rough := true) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var img := Image.create(32, 16 + WALL + 2, false, Image.FORMAT_RGBA8)
	# The rock top, lighter towards the upper left.
	for y in 16:
		for x in 32:
			var dx := x + 0.5 - 16.0
			var dy := y + 0.5 - 8.0
			if absf(dx) > 16.0 - absf(dy):
				continue
			var col := ROCK if rough else ROCK.lightened(0.1)
			var light := -dx * 0.04 - dy * 0.08 + rng.randf_range(-0.35, 0.35) + (0.0 if rough else 0.15)
			if light > 0.35:
				col = ROCK_LIGHT
			elif light < -0.4:
				col = ROCK_DARK
			img.set_pixel(x, y, col)
	# A few boulders on the rough cliff tops.
	for i in (3 if rough else 0):
		var bx := rng.randi_range(9, 22)
		var by := rng.randi_range(4, 10)
		var r := rng.randi_range(2, 3)
		for y in range(by - r, by + r + 1):
			for x in range(bx - r - 1, bx + r + 2):
				var dx := float(x - bx) / (r + 1.0)
				var dy := float(y - by) / r
				if dx * dx + dy * dy > 1.0 or img.get_pixel(x, y).a == 0.0:
					continue
				var col := BOULDER
				if dx + dy < -0.6:
					col = BOULDER_LIGHT
				elif dx + dy > 0.7:
					col = BOULDER_DARK
				img.set_pixel(x, y, col)
	# The sides.
	for x in 32:
		var dx := x + 0.5 - 16.0
		var edge_dy := minf(8.0, 16.0 - absf(dx))
		var low := int(8.0 + edge_dy) - 1 # the lowest hex pixel in this column
		var high := int(8.0 - edge_dy) # the highest
		var front := 4 if absf(dx) <= 8.0 else (5 if dx < 0.0 else 3)
		var back := 1 if absf(dx) <= 8.0 else (0 if dx < 0.0 else 2)
		if front in face:
			var length := WALL + rng.randi_range(-1, 1)
			for k in length:
				var col: Color = WALL_COLORS[front]
				if x % 4 == 0 or (x + k) % 7 == 0:
					col = col.darkened(0.25)
				elif rng.randf() < 0.12:
					col = col.lightened(0.15)
				if k == 0:
					col = WALL_RIM
				elif k == length - 1:
					col = WALL_FOOT
				img.set_pixel(x, low + 1 + k, col)
			img.set_pixel(x, low + 1 + length, SHADOW)
		if back in face:
			img.set_pixel(x, high, DROP)
	return img
