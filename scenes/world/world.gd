class_name World
extends Node2D
## The hex world: builds terrain and objects from a map data file.

const TERRAIN := {
	"grass": Vector2i(0, 0),
	"grass_dark": Vector2i(1, 0),
	"sand": Vector2i(2, 0),
	"water": Vector2i(3, 0),
	"dirt": Vector2i(4, 0),
	"stone": Vector2i(5, 0),
}

## anchor: the pixel in the texture that stands on the hex centre.
const OBJECTS := {
	"tree": {texture = preload("res://art/placeholder/tree.png"), anchor = Vector2(12, 30)},
	"hut": {texture = preload("res://art/placeholder/hut.png"), anchor = Vector2(14, 26)},
	"fire": {texture = preload("res://art/placeholder/fire.png"), anchor = Vector2(8, 10), frames = 2},
	"rock": {texture = preload("res://art/placeholder/rock.png"), anchor = Vector2(6, 8)},
	"caveman": {texture = preload("res://art/placeholder/caveman.png"), anchor = Vector2(6, 12)},
}

@export_file("*.json") var map_path := "res://data/maps/test_island.json"

@onready var _ground: TileMapLayer = $Ground
@onready var _objects: Node2D = $Objects


func _ready() -> void:
	_load_map(map_path)


func get_map_center() -> Vector2:
	return _ground.map_to_local(_ground.get_used_rect().get_center())


func _load_map(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var legend: Dictionary = data.legend
	var rows: Array = data.terrain
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			_ground.set_cell(Vector2i(x, y), 0, TERRAIN[legend[row[x]]])
	for obj: Dictionary in data.objects:
		_spawn(obj.type, Vector2i(obj.cell[0], obj.cell[1]))


func _spawn(type: String, cell: Vector2i) -> void:
	var def: Dictionary = OBJECTS[type]
	var sprite := MapObject.new()
	sprite.texture = def.texture
	sprite.hframes = def.get("frames", 1)
	sprite.centered = false
	sprite.offset = -def.anchor
	sprite.position = _ground.map_to_local(cell)
	_objects.add_child(sprite)
