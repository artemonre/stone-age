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


static func _cube(cell: Vector2i) -> Vector3i:
	var z := cell.y - (cell.x - (cell.x & 1)) / 2
	return Vector3i(cell.x, -cell.x - z, z)


static func _cell(id: int) -> Vector2i:
	return Vector2i(id % 10000, id / 10000)
