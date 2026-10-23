class_name HexAStar
extends AStar2D
## Pathfinding on hexes: every step to a neighbouring hex costs the same, whatever its
## direction on the squashed screen (only the hex's own weight, e.g. wading, makes it dearer).
## Point ids are y * 10000 + x, as in World.


func _compute_cost(_from_id: int, _to_id: int) -> float:
	return 1.0


func _estimate_cost(from_id: int, end_id: int) -> float:
	return float(steps(_cell(from_id), _cell(end_id)))


## Steps between two hexes on an empty map.
static func steps(a: Vector2i, b: Vector2i) -> int:
	var ac := _cube(a)
	var bc := _cube(b)
	return maxi(maxi(absi(ac.x - bc.x), absi(ac.y - bc.y)), absi(ac.z - bc.z))


## The six directions between neighbouring hexes, as cube steps, going round.
const DIRECTIONS: Array[Vector3i] = [Vector3i(1, -1, 0), Vector3i(1, 0, -1), Vector3i(0, 1, -1),
	Vector3i(-1, 1, 0), Vector3i(-1, 0, 1), Vector3i(0, -1, 1)]


## The next hex from a cell in one of the DIRECTIONS.
static func step(cell: Vector2i, direction: Vector3i) -> Vector2i:
	return _from_cube(_cube(cell) + direction)


## Hexes on the straight line from a to b, both included. `nudge` shifts the line a hair to one
## side, so a line running exactly between two hexes can be taken either way.
static func line(a: Vector2i, b: Vector2i, nudge := 0.0) -> Array[Vector2i]:
	var ac := Vector3(_cube(a)) + Vector3(nudge, nudge, -2.0 * nudge)
	var bc := Vector3(_cube(b)) + Vector3(nudge, nudge, -2.0 * nudge)
	var n := steps(a, b)
	var result: Array[Vector2i] = []
	for i in n + 1:
		var t := float(i) / float(n) if n > 0 else 0.0
		result.append(_from_cube(_round_cube(ac.lerp(bc, t))))
	return result


## Every hex within `radius` steps of a centre (the centre included).
static func within(center: Vector2i, radius: int) -> Array[Vector2i]:
	var c := _cube(center)
	var result: Array[Vector2i] = []
	for dx in range(-radius, radius + 1):
		for dy in range(maxi(-radius, -dx - radius), mini(radius, -dx + radius) + 1):
			result.append(_from_cube(Vector3i(c.x + dx, c.y + dy, c.z - dx - dy)))
	return result


static func _round_cube(v: Vector3) -> Vector3i:
	var r := Vector3i(roundi(v.x), roundi(v.y), roundi(v.z))
	var d := Vector3(absf(r.x - v.x), absf(r.y - v.y), absf(r.z - v.z))
	if d.x > d.y and d.x > d.z:
		r.x = -r.y - r.z
	elif d.y > d.z:
		r.y = -r.x - r.z
	else:
		r.z = -r.x - r.y
	return r


static func _from_cube(c: Vector3i) -> Vector2i:
	return Vector2i(c.x, c.z + (c.x - (c.x & 1)) / 2)


static func _cube(cell: Vector2i) -> Vector3i:
	var z := cell.y - (cell.x - (cell.x & 1)) / 2
	return Vector3i(cell.x, -cell.x - z, z)


static func _cell(id: int) -> Vector2i:
	return Vector2i(id % 10000, id / 10000)
