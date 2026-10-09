class_name World
extends Node2D
## The hex world: terrain, objects, pathfinding and the actions hexes offer.

const TERRAIN := {
	"grass": Vector2i(0, 0),
	"grass_dark": Vector2i(1, 0),
	"sand": Vector2i(2, 0),
	"water": Vector2i(3, 0),
	"dirt": Vector2i(4, 0),
	"stone": Vector2i(5, 0),
	"fresh_water": Vector2i(6, 0),
}
const IMPASSABLE_TERRAIN := ["water", "fresh_water"]

## anchor: the pixel in the texture that stands on the hex centre.
const OBJECTS := {
	"tree": {texture = preload("res://art/placeholder/tree.png"), anchor = Vector2(12, 30)},
	"hut": {texture = preload("res://art/placeholder/hut.png"), anchor = Vector2(14, 26)},
	"fire": {texture = preload("res://art/placeholder/fire.png"), anchor = Vector2(8, 10), frames = 2},
	"rock": {texture = preload("res://art/placeholder/rock.png"), anchor = Vector2(6, 8)},
	"crate": {texture = preload("res://art/placeholder/crate.png"), anchor = Vector2(6, 9)},
	"castaway": {texture = preload("res://art/placeholder/caveman.png"), anchor = Vector2(6, 12)},
}

const SEA_COLOR := Color(0.165, 0.353, 0.627)

## Daylight tint over 24 hours: [hour, colour].
const DAYLIGHT := [
	[0.0, Color(0.32, 0.36, 0.58)],
	[4.5, Color(0.32, 0.36, 0.58)],
	[6.0, Color(1.0, 0.78, 0.66)],
	[8.0, Color(1, 1, 1)],
	[17.0, Color(1, 1, 1)],
	[19.0, Color(1.0, 0.72, 0.56)],
	[20.5, Color(0.32, 0.36, 0.58)],
	[24.0, Color(0.32, 0.36, 0.58)],
]

@export_file("*.json") var map_path := "res://data/maps/test_island.json"
@export_file("*.json") var actions_path := "res://data/actions.json"

var player: Character

var _terrain := {}
var _objects := {}
var _actions := {}
var _astar := AStar2D.new()

@onready var _ground: TileMapLayer = $Ground
@onready var _marker: Sprite2D = $Marker
@onready var _things: Node2D = $Objects
@onready var _daylight: CanvasModulate = $Daylight


func _ready() -> void:
	_actions = JSON.parse_string(FileAccess.get_file_as_string(actions_path))
	_load_map(map_path)
	_build_paths()
	GameClock.ticked.connect(func(_m: float) -> void: _update_daylight())
	_update_daylight()


func _draw() -> void:
	draw_rect(Rect2(-10000, -10000, 20000, 20000), SEA_COLOR)


func cell_to_position(cell: Vector2i) -> Vector2:
	return _ground.map_to_local(cell)


func position_to_cell(pos: Vector2) -> Vector2i:
	return _ground.local_to_map(_ground.to_local(pos))


func get_map_rect() -> Rect2:
	var used := _ground.get_used_rect()
	var top_left := cell_to_position(used.position)
	return Rect2(top_left, cell_to_position(used.end - Vector2i.ONE) - top_left)


func get_map_center() -> Vector2:
	return get_map_rect().get_center()


func is_passable(cell: Vector2i) -> bool:
	return _terrain.has(cell) and _terrain[cell] not in IMPASSABLE_TERRAIN and not _objects.has(cell)


func show_marker(cell: Vector2i) -> void:
	_marker.position = cell_to_position(cell)
	_marker.show()


func hide_marker() -> void:
	_marker.hide()


## An action that takes no target, such as waiting.
func make_action(id: String, target: Vector2i) -> Dictionary:
	var action: Dictionary = _actions[id].duplicate(true)
	action.kind = "act"
	action.id = id
	action.target = target
	return action


## What tapping a hex means for a character: {path, action} or {} if impossible.
func plan_tap(character: Character, cell: Vector2i) -> Dictionary:
	var start := character.next_cell()
	var action_id := _action_at(cell)
	if action_id.is_empty():
		if not is_passable(cell) or cell == start:
			return {}
		var path := find_path(start, cell)
		return {path = path} if not path.is_empty() else {}
	# Act from a neighbouring hex: pick the closest reachable one.
	var best: Array[Vector2i] = []
	var found := false
	for side in _ground.get_surrounding_cells(cell):
		if side == start:
			best = []
			found = true
			break
		if is_passable(side):
			var path := find_path(start, side)
			if not path.is_empty() and (not found or path.size() < best.size()):
				best = path
				found = true
	return {path = best, action = make_action(action_id, cell)} if found else {}


## Hexes to step through from start to goal (start excluded); empty if unreachable.
func find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not _astar.has_point(_id(start)) or not _astar.has_point(_id(goal)):
		return result
	for point in _astar.get_point_path(_id(start), _id(goal)):
		result.append(position_to_cell(point))
	if not result.is_empty():
		result.remove_at(0)
	return result


func _action_at(cell: Vector2i) -> String:
	var object_type: String = _objects[cell].type if _objects.has(cell) else ""
	for id: String in _actions:
		var action: Dictionary = _actions[id]
		if action.has("object") and action.object == object_type:
			return id
		if action.has("terrain") and action.terrain == _terrain.get(cell, ""):
			return id
	return ""


func _id(cell: Vector2i) -> int:
	return cell.y * 10000 + cell.x


func _load_map(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var legend: Dictionary = data.legend
	var rows: Array = data.terrain
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var cell := Vector2i(x, y)
			_terrain[cell] = legend[row[x]]
			_ground.set_cell(cell, 0, TERRAIN[_terrain[cell]])
	for obj: Dictionary in data.objects:
		_spawn(obj.type, Vector2i(obj.cell[0], obj.cell[1]))


func _spawn(type: String, cell: Vector2i) -> void:
	var def: Dictionary = OBJECTS[type]
	var sprite: MapObject = Character.new() if type == "castaway" else MapObject.new()
	sprite.type = type
	sprite.texture = def.texture
	sprite.hframes = def.get("frames", 1)
	sprite.centered = false
	sprite.offset = -def.anchor
	sprite.position = cell_to_position(cell)
	_things.add_child(sprite)
	if sprite is Character:
		sprite.setup(self, cell)
		player = sprite
	else:
		_objects[cell] = sprite


func _build_paths() -> void:
	for cell: Vector2i in _terrain:
		if is_passable(cell):
			_astar.add_point(_id(cell), cell_to_position(cell))
	for cell: Vector2i in _terrain:
		if not _astar.has_point(_id(cell)):
			continue
		for side in _ground.get_surrounding_cells(cell):
			if _astar.has_point(_id(side)):
				_astar.connect_points(_id(cell), _id(side))


func _update_daylight() -> void:
	var h := GameClock.hour()
	for i in DAYLIGHT.size() - 1:
		var a: Array = DAYLIGHT[i]
		var b: Array = DAYLIGHT[i + 1]
		if h >= a[0] and h <= b[0]:
			_daylight.color = (a[1] as Color).lerp(b[1], (h - a[0]) / (b[0] - a[0]))
			return
