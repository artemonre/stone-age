class_name Animals
extends Node2D
## The island's animals that are seen (docs/design/living_island.md), drawn only in hexes in
## sight. Food stays amounts on hexes; these show where it is and make the island feel alive.
## - Wild animals move on the game clock (they stand still while the game waits): coconut crabs
##   out on their hexes at night, seabirds circling the bird cliffs by day and sitting on them at
##   dusk.
## - Life (lizards in the day, fruit bats at dusk and night) moves in real time, also while the
##   game is paused, and never changes anything in the game.

## How many lizards and bats are about near the character.
const LIZARDS := 2
const BATS := 3
## Real seconds between looking for animals to show (moving is every frame).
const REFRESH_SECONDS := 0.5
## Dusk and dawn, hours around sunset and sunrise when birds come home and bats fly.
const DUSK_HOURS := 1.5

const TEXTURES := {
	crab = preload("res://art/placeholder/animals/coconut_crab.png"),
	bird = preload("res://art/placeholder/animals/seabird.png"),
	lizard = preload("res://art/placeholder/animals/lizard.png"),
	bat = preload("res://art/placeholder/animals/bat.png"),
	fin = preload("res://art/placeholder/animals/fin.png"),
	snake = preload("res://art/placeholder/animals/sea_snake.png"),
}

var world: World

## Wild animals on hexes: {key: Sprite2D}; life near the character: [{sprite, kind, from, to, t}].
var _wild := {}
var _life := []
var _since_refresh := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	y_sort_enabled = true
	_rng.randomize()


func _process(delta: float) -> void:
	if world == null or world.player == null:
		return
	_since_refresh += delta
	if _since_refresh >= REFRESH_SECONDS:
		_since_refresh = 0.0
		_refresh_wild()
		_refresh_life()
	_move_wild()
	_move_life(delta)


# --- Wild animals (the game clock) --------------------------------------------------

func _refresh_wild() -> void:
	var want := {}
	var night := not GameClock.is_daylight()
	for cell: Vector2i in world._visible:
		if night and world.resource_left(cell, "coconut_crab") > 0:
			want["crab:%d,%d" % [cell.x, cell.y]] = {kind = "crab", cell = cell, n = 0}
		if world.sea_snake_rests(cell):
			want["snake:%d,%d" % [cell.x, cell.y]] = {kind = "snake", cell = cell, n = 0}
	if world.in_sight(world.shark):
		want["fin"] = {kind = "fin", cell = world.shark, n = 0}
	var cliffs = world.place("bird_cliffs")
	if cliffs is Array and _birds_out():
		for cell: Vector2i in cliffs:
			if world.in_sight(cell):
				for n in 2:
					want["bird:%d,%d:%d" % [cell.x, cell.y, n]] = {kind = "bird", cell = cell, n = n}
	for key: String in _wild.keys():
		if not want.has(key):
			_wild[key].queue_free()
			_wild.erase(key)
	for key: String in want:
		if not _wild.has(key):
			var sprite := Sprite2D.new()
			sprite.texture = TEXTURES[want[key].kind]
			sprite.set_meta("info", want[key])
			add_child(sprite)
			_wild[key] = sprite


## The kinds of wild animals shown on a hex now ("snake", "crab", "fin", "bird").
func seen_on(cell: Vector2i) -> Array[String]:
	var kinds: Array[String] = []
	for sprite: Sprite2D in _wild.values():
		var info: Dictionary = sprite.get_meta("info")
		if info.cell == cell and info.kind not in kinds:
			kinds.append(info.kind)
	return kinds


## Seabirds are out by day; at dusk they come home to the cliffs; at night they sleep there.
func _birds_out() -> bool:
	var hour := GameClock.hour()
	return hour >= GameClock.SUNRISE and hour < GameClock.SUNSET + DUSK_HOURS


func _move_wild() -> void:
	var minutes := GameClock.minutes
	var hour := GameClock.hour()
	var dusk := hour >= GameClock.SUNSET - DUSK_HOURS
	for sprite: Sprite2D in _wild.values():
		var info: Dictionary = sprite.get_meta("info")
		var centre := world.cell_to_position(info.cell)
		var seed := float(info.cell.x * 13 + info.cell.y * 7 + info.n * 31)
		match info.kind:
			"fin":
				# The fin cuts through the water, following the shark from hex to hex.
				info.cell = world.shark
				var w := minutes / 4.0
				sprite.position = world.cell_to_position(world.shark) + Vector2(sin(w) * 6.0, 2.0).round()
				sprite.flip_h = cos(w) < 0.0
			"snake":
				# Resting, now and then shifting a little.
				sprite.position = centre + Vector2(sin(minutes / 40.0 + seed) * 2.0, 3.0).round()
			"crab":
				# A crab scuttles about its hex, sideways, now and then.
				var t := minutes / 6.0 + seed
				sprite.position = centre + Vector2(sin(t) * 7.0, cos(t * 0.7) * 3.0).round()
			"bird":
				if dusk:
					# Back on the cliff for the night.
					sprite.position = centre + Vector2(-4.0 + info.n * 8.0, -10.0)
				else:
					var a := minutes / 9.0 + seed
					sprite.position = centre + Vector2(cos(a) * 14.0, -22.0 + sin(a) * 5.0).round()
					sprite.flip_h = sin(a) < 0.0


# --- Life near the character (real time, also while paused) ---------------------------

func _refresh_life() -> void:
	var hour := GameClock.hour()
	var lizards := LIZARDS if GameClock.is_daylight() else 0
	var bats := BATS if (hour >= GameClock.SUNSET - 0.5 or hour < GameClock.SUNRISE) else 0
	for kind: String in ["lizard", "bat"]:
		var want := lizards if kind == "lizard" else bats
		var mine := _life.filter(func(l: Dictionary) -> bool: return l.kind == kind)
		# Gone out of sight, or too many: away with them.
		for l: Dictionary in mine:
			if mine.size() > want or not world.in_sight(world.position_to_cell(l.sprite.position)):
				l.sprite.queue_free()
				_life.erase(l)
				mine.erase(l)
		while mine.size() < want:
			var spot := _spot_for(kind)
			if spot.x == -9999:
				break
			var sprite := Sprite2D.new()
			sprite.texture = TEXTURES[kind]
			var pos := world.cell_to_position(spot) + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-3, 3))
			if kind == "bat":
				pos.y -= 26.0
			sprite.position = pos
			add_child(sprite)
			var l := {sprite = sprite, kind = kind, from = pos, to = pos, t = 1.0, wait = _rng.randf_range(0.5, 2.0)}
			_life.append(l)
			mine.append(l)


## A hex in sight for a lizard (open land) or a bat (near trees or cliffs).
func _spot_for(kind: String) -> Vector2i:
	var cells: Array = world._visible.keys().filter(func(c: Vector2i) -> bool:
		if not world.is_passable(c) or world.terrain_at(c) in ["shallow", "reef"] or c == world.player.cell:
			return false
		if kind == "bat":
			return world.has_shade(c) or world.terrain_at(c) == "stone"
		return true)
	if cells.is_empty():
		return Vector2i(-9999, -9999)
	return cells[_rng.randi() % cells.size()]


func _move_life(delta: float) -> void:
	for l: Dictionary in _life:
		var sprite: Sprite2D = l.sprite
		if l.kind == "lizard":
			# Dash, stop, look around, dash again.
			if l.t >= 1.0:
				l.wait -= delta
				if l.wait <= 0.0:
					l.from = sprite.position
					l.to = sprite.position + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-6, 6))
					if not world.is_passable(world.position_to_cell(l.to)):
						l.to = l.from
					l.t = 0.0
					l.wait = _rng.randf_range(0.8, 3.0)
			else:
				l.t = minf(1.0, l.t + delta * 2.5)
				sprite.position = l.from.lerp(l.to, l.t).round()
				sprite.flip_h = l.to.x < l.from.x
		else:
			# Fluttering loops.
			l.t += delta
			var t: float = l.t
			sprite.position = (l.from + Vector2(sin(t * 1.7) * 18.0, sin(t * 3.1) * 6.0)).round()
			sprite.flip_h = cos(t * 1.7) < 0.0
