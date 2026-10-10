class_name World
extends Node2D
## The hex world: terrain, objects, piles of items, fires, pathfinding, and how
## weather and time act on things lying around. Action logic lives in ActionRules.

signal message(text: String)
## Items in a place changed (a pile, the crate...): open windows refresh.
signal storage_changed
## An action asks to show what is kept on a hex (the crate, a pile).
signal window_requested(cell: Vector2i)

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

## Heights are in half-levels: 0 ground, 1 a slope, 2 a plateau one level up, and so on.
## A step of one half-level is walkable; two or more is a cliff wall (mountains).
const HALF_LEVEL_PX := 6
const MAX_STEP := 1
const CLIFFS := [
	null,
	preload("res://art/placeholder/cliff_1.png"),
	preload("res://art/placeholder/cliff_2.png"),
	preload("res://art/placeholder/cliff_3.png"),
	preload("res://art/placeholder/cliff_4.png"),
]
const TILES_TEXTURE := preload("res://art/placeholder/hex_tiles.png")
const TILE_SIZE := Vector2i(32, 22)
## A hex raised at least this many half-levels above its neighbour counts as a mountain.
const MOUNTAIN_HEIGHT := 2

## Tall things (raised ground, trees) standing in front of the character turn see-through,
## so the character is never lost behind them.
const SEE_THROUGH_ALPHA := 0.45
const SEE_THROUGH_DEPTH := 40.0
const SEE_THROUGH_WIDTH := 18.0

## anchor: the pixel in the texture that stands on the hex centre.
const OBJECTS := {
	"tree": {texture = preload("res://art/placeholder/tree.png"), anchor = Vector2(12, 30), blocks = true},
	"rock": {texture = preload("res://art/placeholder/rock.png"), anchor = Vector2(6, 8), blocks = true},
	"crate": {texture = preload("res://art/placeholder/crate.png"), anchor = Vector2(6, 9), storage = 20},
	"suitcase": {texture = preload("res://art/placeholder/suitcase.png"), anchor = Vector2(7, 11), storage = 12},
	"fireplace": {texture = preload("res://art/placeholder/fireplace.png"), anchor = Vector2(8, 10)},
	"lean_to": {texture = preload("res://art/placeholder/lean_to.png"), anchor = Vector2(15, 21), storage = 12},
	"castaway": {texture = preload("res://art/placeholder/castaway.png"), anchor = Vector2(6, 12)},
}
const FIRE_TEXTURE := preload("res://art/placeholder/fire.png")
const FIRE_ANCHOR := Vector2(8, 10)
const PILE_LOOKS := {
	"logs": [preload("res://art/placeholder/logs.png"), Vector2(9, 8)],
	"debris": [preload("res://art/placeholder/debris.png"), Vector2(8, 8)],
	"pile": [preload("res://art/placeholder/pile.png"), Vector2(7, 8)],
}
const MAX_FUEL := 720.0
const LEAN_TO_METAL := preload("res://art/placeholder/lean_to_metal.png")
## A shelter loses this much condition per game day; three times as much in rain.
const SHELTER_WEAR_PER_DAY := 4.0
const SHELTER_RAIN_WEAR := 3.0
## Rest recovers faster in shade, more in a shelter, most on bedding (docs/design/actions.md).
const SHADE_REST_BONUS := 1.25
const SHELTER_REST_BONUS := 1.5
## Bedding: how comfortable it is, how fast it wears (percent per day), and what it takes.
const BEDDING := {
	"grass": {name = "grass bedding", rest_bonus = 2.0, wear_per_day = 25.0, item = "tinder", count = 5},
	"leaves": {name = "leaf bedding", rest_bonus = 1.75, wear_per_day = 8.0, item = "leaves", count = 6},
}
## Wet things dry in the sun after this many game minutes, faster next to a fire.
const DRY_MINUTES := 180.0
const DRY_MINUTES_BY_FIRE := 60.0

const SEA_COLOR := Color(0.165, 0.353, 0.627)
const RAIN_TINT := Color(0.72, 0.78, 0.88)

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

var player: Character
var rules := ActionRules.new(self)
## Chance that untreated fresh water makes you sick.
var water_risk := 0.25

var _terrain := {}
## One object per hex (tree, crate, fireplace...), excluding piles.
var _objects := {}
var _piles := {}
var _washups := []
## Raised ground and trees, for turning them see-through.
var _tall: Array[Node2D] = []
## Height of each hex in half-levels (only hexes above the ground are stored).
var _heights := {}
var _astar := AStar2D.new()

@onready var _ground: TileMapLayer = $Ground
@onready var _marker: Sprite2D = $Marker
@onready var _things: Node2D = $Objects
@onready var _daylight: CanvasModulate = $Daylight


func _ready() -> void:
	_load_map(map_path, SaveGame.load_data())
	_build_paths()
	GameClock.ticked.connect(_on_ticked)
	Weather.changed.connect(func(_r: bool) -> void: _update_daylight())
	_update_daylight()


func _process(_delta: float) -> void:
	if player == null:
		return
	var standing := height_px(player.cell)
	for t in _tall:
		if not is_instance_valid(t):
			continue
		var d := t.position - player.position
		var raised: float = t.get_meta("raised", 0.0)
		# Raised ground hides the character only if it is higher than where they stand;
		# a tree hides them at its own level too.
		var higher: bool = raised >= standing if t.get_meta("tree", false) else raised > standing
		var covers: bool = higher and d.y > 0.0 and d.y <= SEE_THROUGH_DEPTH + raised \
			and absf(d.x) <= SEE_THROUGH_WIDTH
		t.modulate.a = SEE_THROUGH_ALPHA if covers else 1.0


func _draw() -> void:
	draw_rect(Rect2(-10000, -10000, 20000, 20000), SEA_COLOR)


# --- Geometry -------------------------------------------------------------

func cell_to_position(cell: Vector2i) -> Vector2:
	return _ground.map_to_local(cell)


## Height of a hex in half-levels.
func height(cell: Vector2i) -> int:
	return _heights.get(cell, 0)


## How far a hex is drawn above the ground, in art pixels.
func height_px(cell: Vector2i) -> float:
	return height(cell) * HALF_LEVEL_PX


## Where things stand on a hex as drawn: raised hexes are drawn higher.
func surface_position(cell: Vector2i) -> Vector2:
	return cell_to_position(cell) - Vector2(0, height_px(cell))


## Whether one can step between two neighbouring hexes (not up or down a cliff).
func can_step(a: Vector2i, b: Vector2i) -> bool:
	return absi(height(a) - height(b)) <= MAX_STEP


## The hex under a point on screen, taking raised hexes into account: the front-most
## hex whose drawn (raised) outline contains the point.
func pick_cell(pos: Vector2) -> Vector2i:
	var best := position_to_cell(pos)
	var best_y := -INF
	var candidates := {}
	for k in range(0, 9):
		var c := position_to_cell(pos + Vector2(0, k * HALF_LEVEL_PX))
		candidates[c] = true
		for side in neighbors(c):
			candidates[side] = true
	for c: Vector2i in candidates:
		if not _terrain.has(c):
			continue
		var local := pos - surface_position(c)
		if absf(local.y) <= 8.0 and absf(local.x) <= 16.0 - absf(local.y):
			var y := cell_to_position(c).y
			if y > best_y:
				best_y = y
				best = c
	return best


func position_to_cell(pos: Vector2) -> Vector2i:
	return _ground.local_to_map(_ground.to_local(pos))


func get_map_rect() -> Rect2:
	var used := _ground.get_used_rect()
	var top_left := cell_to_position(used.position)
	return Rect2(top_left, cell_to_position(used.end - Vector2i.ONE) - top_left)


func get_map_center() -> Vector2:
	return get_map_rect().get_center()


func neighbors(cell: Vector2i) -> Array[Vector2i]:
	return _ground.get_surrounding_cells(cell)


## The same hex or a neighbouring one that can be reached (not across a cliff).
func is_near(a: Vector2i, b: Vector2i) -> bool:
	return a == b or (b in neighbors(a) and can_step(a, b))


func terrain_at(cell: Vector2i) -> String:
	return _terrain.get(cell, "")


func object_at(cell: Vector2i) -> MapObject:
	return _objects.get(cell)


func pile_at(cell: Vector2i) -> MapObject:
	return _piles.get(cell)


func is_passable(cell: Vector2i) -> bool:
	if not _terrain.has(cell) or _terrain[cell] in IMPASSABLE_TERRAIN:
		return false
	var obj := object_at(cell)
	return obj == null or not OBJECTS[obj.type].get("blocks", false)


## A tree on this hex or next to it gives shade.
func has_shade(cell: Vector2i) -> bool:
	for c in [cell] + neighbors(cell):
		var obj := object_at(c)
		if obj and obj.type == "tree":
			return true
	return false


func shelter_at(cell: Vector2i) -> MapObject:
	var obj := object_at(cell)
	return obj if obj and obj.type == "lean_to" else null


## A lean-to leans on a tree or a mountain (a cliff wall rising next to it).
func has_shelter_support(cell: Vector2i) -> bool:
	for c in neighbors(cell):
		var obj := object_at(c)
		if (obj and obj.type == "tree") or height(c) - height(cell) >= MOUNTAIN_HEIGHT:
			return true
	return false


## On a mountain: raised at least a full level above the ground.
func is_mountain(cell: Vector2i) -> bool:
	return height(cell) >= MOUNTAIN_HEIGHT


func lit_fire_near(cell: Vector2i) -> MapObject:
	for c in [cell] + neighbors(cell):
		var obj := object_at(c)
		if obj and obj.type == "fireplace" and obj.fuel > 0.0:
			return obj
	return null


## Display name of what is on a hex: its object, or else its terrain.
func describe(cell: Vector2i) -> String:
	var obj := object_at(cell)
	if obj and obj.type == "fireplace":
		return "Fire  ·  %d h left" % ceili(obj.fuel / 60.0) if obj.fuel > 0.0 else "Fireplace"
	if obj and obj.type == "lean_to":
		var text := "Lean-to  ·  %d%%" % roundi(obj.durability)
		if not obj.bedding.is_empty():
			text += "  ·  %s" % BEDDING[obj.bedding].name
		return text
	var key: String = obj.type if obj else terrain_at(cell)
	if key == "water":
		key = "sea"
	elif key.is_empty() and pile_at(cell):
		key = "pile"
	var text := key.replace("_", " ")
	text = text.left(1).to_upper() + text.substr(1)
	if is_mountain(cell):
		return "Mountain  ·  " + text.to_lower()
	if height(cell) > 0:
		return "Slope  ·  " + text.to_lower()
	return text


## How far above the hex centre the thing on it reaches, in art pixels.
func object_height(cell: Vector2i) -> float:
	var obj := object_at(cell)
	return (OBJECTS[obj.type].anchor.y if obj else 8.0) + height_px(cell)


func show_marker(cell: Vector2i) -> void:
	_marker.position = surface_position(cell)
	_marker.show()


func hide_marker() -> void:
	_marker.hide()


# --- Moving around ---------------------------------------------------------

## Walking to a free hex: {path} or {} if impossible.
func plan_walk(character: Character, cell: Vector2i) -> Dictionary:
	var start := character.next_cell()
	if not is_passable(cell) or cell == start:
		return {}
	var path := find_path(start, cell)
	return {path = path} if not path.is_empty() else {}


## Doing an action on a hex: {path, action} or {} if it can't be reached.
## Most actions are done from the hex itself or a neighbour; some need standing on it.
func plan_action(character: Character, cell: Vector2i, id: String) -> Dictionary:
	var start := character.next_cell()
	var action := rules.make_task(id, cell)
	if Data.action(id).get("target") == "self":
		action.target = start
		return {path = [], action = action}
	if Data.action(id).get("stand_on", false):
		if start == cell:
			return {path = [], action = action}
		var path := find_path(start, cell)
		return {path = path, action = action} if not path.is_empty() else {}
	if is_near(start, cell):
		return {path = [], action = action}
	var best: Array[Vector2i] = []
	var found := false
	for side in neighbors(cell):
		if is_passable(side):
			var path := find_path(start, side)
			if not path.is_empty() and (not found or path.size() < best.size()):
				best = path
				found = true
	return {path = best, action = action} if found else {}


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


# --- Objects and piles -----------------------------------------------------

func add_object(type: String, cell: Vector2i) -> MapObject:
	var obj := _spawn(type, cell)
	_update_path_point(cell)
	return obj


## Removes the object on a hex (a chopped tree) and opens the hex for walking.
func remove_object(cell: Vector2i) -> void:
	var obj := object_at(cell)
	if obj == null:
		return
	obj.queue_free()
	_objects.erase(cell)
	_update_path_point(cell)


## Puts items on the ground; they join the pile on that hex.
func drop(cell: Vector2i, item: Dictionary) -> void:
	if item.is_empty() or item.count <= 0:
		return
	var pile := pile_at(cell)
	if pile == null:
		pile = _spawn("pile", cell)
	pile.storage.add(item)


func drop_all(cell: Vector2i, items: Array) -> void:
	for item: Dictionary in items:
		drop(cell, item)


## What is kept on a hex for the inventory window: an object's storage, else the pile.
func storage_at(cell: Vector2i) -> Storage:
	var obj := object_at(cell)
	if obj and obj.storage:
		return obj.storage
	var pile := pile_at(cell)
	return pile.storage if pile else null


func light_fire(obj: MapObject, minutes: float) -> void:
	obj.fuel = minf(MAX_FUEL, obj.fuel + minutes)
	_update_fire_look(obj)


# --- Time and weather -----------------------------------------------------

## What the surroundings do to a character's body right now.
func body_context(character: Character) -> Dictionary:
	var hour := GameClock.hour()
	var task := character.current_task()
	var target := Body.COMFORT
	var shelter := shelter_at(character.cell)
	var shade := shelter != null or has_shade(character.cell)
	if not Weather.raining and hour > 8.0 and hour < 18.0:
		target += 30.0 * sin(PI * (hour - 8.0) / 10.0) * (0.4 if shade else 1.0)
	if hour < 6.0 or hour >= 20.0:
		target -= 12.0
	if Weather.raining and shelter == null:
		target -= 12.0
	if character.wears_wet_clothes():
		target -= 12.0
	if lit_fire_near(character.cell):
		target += 25.0
	if not task.is_empty() and (task.kind == "walk" or task.has("costs")):
		target += 5.0
	return {
		target_temperature = target,
		resting = task.get("resting", false),
		sleeping = task.get("sleeping", false),
		rest_bonus = _rest_bonus(shelter, shade),
	}


func _rest_bonus(shelter: MapObject, shade: bool) -> float:
	if shelter:
		return BEDDING[shelter.bedding].rest_bonus if not shelter.bedding.is_empty() else SHELTER_REST_BONUS
	return SHADE_REST_BONUS if shade else 1.0


func _on_ticked(minutes: float) -> void:
	_update_daylight()
	_burn_fires(minutes)
	_wear_shelters(minutes)
	_weather_on_piles(minutes)
	if player:
		_weather_on_character(player, minutes)
	_check_washups()


func _burn_fires(minutes: float) -> void:
	for obj: MapObject in _objects.values():
		if obj.type != "fireplace" or obj.fuel <= 0.0:
			continue
		obj.fuel = maxf(0.0, obj.fuel - minutes * (2.0 if Weather.raining else 1.0))
		if obj.fuel <= 0.0:
			_update_fire_look(obj)
			message.emit("The fire went out.")


func _wear_shelters(minutes: float) -> void:
	var days := minutes / GameClock.MINUTES_PER_DAY
	for obj: MapObject in _objects.values():
		if obj.type != "lean_to":
			continue
		obj.durability -= SHELTER_WEAR_PER_DAY * days * (SHELTER_RAIN_WEAR if Weather.raining else 1.0)
		if not obj.bedding.is_empty():
			obj.bedding_left -= BEDDING[obj.bedding].wear_per_day * days
			if obj.bedding_left <= 0.0:
				obj.bedding = ""
				message.emit("The bedding in the lean-to is worn out.")
		if obj.durability <= 0.0:
			var cell := position_to_cell(obj.position)
			for s in obj.storage.stacks:
				drop(cell, s)
			remove_object(cell)
			message.emit("The lean-to collapsed.")


## Puts up a lean-to; an aluminium roof looks different.
func build_lean_to(cell: Vector2i, roof: String) -> void:
	var obj := add_object("lean_to", cell)
	obj.roof = roof
	if roof == "aluminium_sheet":
		obj.texture = LEAN_TO_METAL


## Rain soaks piles, the sun dries them, materials decay. Piles are few and cheap to update.
func _weather_on_piles(minutes: float) -> void:
	var sunny := not Weather.raining and GameClock.hour() > 7.0 and GameClock.hour() < 18.0
	for cell: Vector2i in _piles.keys():
		var storage: Storage = _piles[cell].storage
		var by_fire := lit_fire_near(cell) != null
		var changed := false
		for s in storage.stacks:
			s.age += minutes
			changed = _wet_or_dry(s, minutes, sunny, by_fire) or changed
			var days := float(Data.item(s.id).get("decay_days", 0.0))
			if days > 0.0 and s.age >= days * GameClock.MINUTES_PER_DAY:
				s.count = 0
				changed = true
		if changed:
			storage.prune()


func _weather_on_character(character: Character, minutes: float) -> void:
	if Weather.raining and shelter_at(character.cell):
		return
	var sunny := not Weather.raining and GameClock.hour() > 7.0 and GameClock.hour() < 18.0
	var by_fire := lit_fire_near(character.cell) != null
	var changed := false
	for s in character.worn_and_hand_stacks():
		changed = _wet_or_dry(s, minutes, sunny, by_fire) or changed
	if changed:
		character.inventory.changed.emit()


## Returns true if the stack became wet or dry.
func _wet_or_dry(s: Dictionary, minutes: float, sunny: bool, by_fire: bool) -> bool:
	if not Data.item(s.id).get("wets", false):
		return false
	if Weather.raining:
		if not s.data.get("wet", false):
			s.data.wet = true
			s.data.erase("drying")
			return true
		return false
	if s.data.get("wet", false) and (sunny or by_fire):
		s.data.drying = float(s.data.get("drying", 0.0)) + minutes
		if s.data.drying >= (DRY_MINUTES_BY_FIRE if by_fire else DRY_MINUTES):
			s.data.erase("wet")
			s.data.erase("drying")
			return true
	return false


func _check_washups() -> void:
	var now := GameClock.minutes
	for w: Dictionary in _washups.duplicate():
		if now >= (float(w.day) - 1.0) * GameClock.MINUTES_PER_DAY + float(w.hour) * 60.0:
			var cell := Vector2i(w.cell[0], w.cell[1])
			for item: Dictionary in w.items:
				drop(cell, Data.stack(item.id, int(item.get("count", 1)), item.get("data", {})))
			_update_pile_look(cell)
			_washups.erase(w)
			message.emit(w.message)
			storage_changed.emit()


func _update_daylight() -> void:
	var h := GameClock.hour()
	for i in DAYLIGHT.size() - 1:
		var a: Array = DAYLIGHT[i]
		var b: Array = DAYLIGHT[i + 1]
		if h >= a[0] and h <= b[0]:
			var color := (a[1] as Color).lerp(b[1], (h - a[0]) / (b[0] - a[0]))
			_daylight.color = color * RAIN_TINT if Weather.raining else color
			return


# --- Setup ----------------------------------------------------------------

func _id(cell: Vector2i) -> int:
	return cell.y * 10000 + cell.x


## Everything that changes during a game, for the save file. Terrain comes from the map file.
func save_state() -> Dictionary:
	var objects := []
	for cell: Vector2i in _objects:
		var obj: MapObject = _objects[cell]
		objects.append({
			type = obj.type, cell = [cell.x, cell.y],
			storage = obj.storage.stacks if obj.storage else [],
			fuel = obj.fuel, durability = obj.durability, roof = obj.roof,
			bedding = obj.bedding, bedding_left = obj.bedding_left,
		})
	var piles := []
	for cell: Vector2i in _piles:
		piles.append({cell = [cell.x, cell.y], items = _piles[cell].storage.stacks})
	return {
		clock = GameClock.to_save(),
		weather = Weather.to_save(),
		objects = objects,
		piles = piles,
		washups = _washups,
		player = player.to_save(),
	}


## Builds the world from the map file, or, when there is a saved game, its terrain from the
## map file and everything else from the save.
func _load_map(path: String, saved: Dictionary) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	water_risk = float(data.get("water_risk", water_risk))
	var heights: Array = data.get("heights", [])
	for y in heights.size():
		var row: String = heights[y]
		for x in row.length():
			if int(row[x]) > 0:
				_heights[Vector2i(x, y)] = int(row[x])
	var legend: Dictionary = data.legend
	var rows: Array = data.terrain
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var cell := Vector2i(x, y)
			_terrain[cell] = legend[row[x]]
			_ground.set_cell(cell, 0, TERRAIN[_terrain[cell]])
			if height(cell) > 0:
				_add_raised_hex(cell)
	if not saved.is_empty():
		_restore(saved)
		return
	for obj: Dictionary in data.objects:
		var cell := Vector2i(obj.cell[0], obj.cell[1])
		var sprite := _spawn(obj.type, cell)
		for item: Dictionary in obj.get("storage", []):
			sprite.storage.add(Data.stack(item.id, int(item.get("count", 1)), item.get("data", {})))
		if sprite is Character:
			for slot: String in obj.get("worn", {}):
				sprite.inventory.wear(Data.stack(obj.worn[slot]))
			for item: Dictionary in obj.get("carry", []):
				sprite.inventory.add(Data.stack(item.id, int(item.get("count", 1)), item.get("data", {})))
	for pile: Dictionary in data.get("piles", []):
		var cell := Vector2i(pile.cell[0], pile.cell[1])
		for item: Dictionary in pile.items:
			drop(cell, Data.stack(item.id, int(item.get("count", 1)), item.get("data", {})))
	_washups = data.get("washups", [])


## A raised hex: its tile lifted up, with a rock wall under it down to the ground. It sorts
## by its ground position, so it hides what is behind it and is hidden by what is in front.
func _add_raised_hex(cell: Vector2i) -> void:
	var raised := Node2D.new()
	raised.position = cell_to_position(cell)
	raised.set_meta("raised", height_px(cell))
	var wall := Sprite2D.new()
	wall.texture = CLIFFS[mini(height(cell), CLIFFS.size() - 1)]
	wall.centered = false
	wall.offset = Vector2(-16, -(8 + height_px(cell)))
	raised.add_child(wall)
	var top := Sprite2D.new()
	top.texture = TILES_TEXTURE
	top.region_enabled = true
	top.region_rect = Rect2(Vector2(TERRAIN[_terrain[cell]] * TILE_SIZE), Vector2(TILE_SIZE))
	top.position = Vector2(0, -height_px(cell))
	raised.add_child(top)
	_things.add_child(raised)
	_tall.append(raised)


func _restore(saved: Dictionary) -> void:
	GameClock.from_save(saved.clock)
	Weather.from_save(saved.weather)
	for o: Dictionary in saved.objects:
		var obj := _spawn(o.type, Vector2i(o.cell[0], o.cell[1]))
		obj.fuel = float(o.get("fuel", 0.0))
		obj.durability = float(o.get("durability", 100.0))
		obj.roof = o.get("roof", "")
		obj.bedding = o.get("bedding", "")
		obj.bedding_left = float(o.get("bedding_left", 0.0))
		for s: Dictionary in o.get("storage", []):
			obj.storage.add(s)
		if obj.type == "fireplace" and obj.fuel > 0.0:
			_update_fire_look(obj)
		if obj.roof == "aluminium_sheet":
			obj.texture = LEAN_TO_METAL
	for p: Dictionary in saved.piles:
		var cell := Vector2i(p.cell[0], p.cell[1])
		for s: Dictionary in p.items:
			drop(cell, s)
		for i in mini(p.items.size(), pile_at(cell).storage.stacks.size()):
			pile_at(cell).storage.stacks[i].age = float(p.items[i].get("age", 0.0))
	_washups = saved.get("washups", [])
	var p: Dictionary = saved.player
	_spawn("castaway", Vector2i(p.cell[0], p.cell[1]))
	player.from_save(p)


func _spawn(type: String, cell: Vector2i) -> MapObject:
	var sprite: MapObject = Character.new() if type == "castaway" else MapObject.new()
	sprite.type = type
	sprite.centered = false
	sprite.position = cell_to_position(cell)
	if type == "pile":
		sprite.storage = Storage.new()
		sprite.storage.changed.connect(func() -> void: _on_pile_changed(cell))
		_piles[cell] = sprite
	else:
		var def: Dictionary = OBJECTS[type]
		sprite.texture = def.texture
		sprite.hframes = def.get("frames", 1)
		sprite.offset = -def.anchor - Vector2(0, height_px(cell))
		if def.has("storage"):
			sprite.storage = Storage.new(def.storage)
			sprite.storage.changed.connect(storage_changed.emit)
	_things.add_child(sprite)
	if type == "tree":
		sprite.set_meta("tree", true)
		sprite.set_meta("raised", height_px(cell))
		_tall.append(sprite)
	if sprite is Character:
		sprite.setup(self, cell)
		player = sprite
	elif type != "pile":
		_objects[cell] = sprite
	if type == "pile":
		_update_pile_look(cell)
	return sprite


func _on_pile_changed(cell: Vector2i) -> void:
	var pile := pile_at(cell)
	if pile and pile.storage.is_empty():
		# Removed at the end of the frame, in case something taken from it is put back.
		_remove_pile_if_empty.call_deferred(cell)
	elif pile:
		_update_pile_look(cell)
	storage_changed.emit()


func _remove_pile_if_empty(cell: Vector2i) -> void:
	var pile := pile_at(cell)
	if pile and pile.storage.is_empty():
		pile.queue_free()
		_piles.erase(cell)
		storage_changed.emit()


func _update_pile_look(cell: Vector2i) -> void:
	var pile := pile_at(cell)
	if pile == null:
		return
	var look := "pile"
	if pile.storage.count("logs") > 0:
		look = "logs"
	elif pile.storage.stacks.all(func(s: Dictionary) -> bool: return Data.item(s.id).get("debris", false)):
		look = "debris"
	pile.set_look(PILE_LOOKS[look][0], 1, PILE_LOOKS[look][1] + Vector2(0, height_px(cell)))


func _update_fire_look(obj: MapObject) -> void:
	var lift := Vector2(0, height_px(position_to_cell(obj.position)))
	if obj.fuel > 0.0:
		obj.set_look(FIRE_TEXTURE, 2, FIRE_ANCHOR + lift)
	else:
		obj.set_look(OBJECTS.fireplace.texture, 1, OBJECTS.fireplace.anchor + lift)


func _build_paths() -> void:
	for cell: Vector2i in _terrain:
		_update_path_point(cell)


## Adds or removes a hex from pathfinding after its object changed.
func _update_path_point(cell: Vector2i) -> void:
	if not _terrain.has(cell):
		return
	var id := _id(cell)
	if is_passable(cell):
		if not _astar.has_point(id):
			_astar.add_point(id, cell_to_position(cell))
		for side in neighbors(cell):
			if _astar.has_point(_id(side)) and can_step(cell, side) \
					and not _astar.are_points_connected(id, _id(side)):
				_astar.connect_points(id, _id(side))
	elif _astar.has_point(id):
		_astar.remove_point(id)
