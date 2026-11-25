class_name World
extends Node2D
## The hex world: terrain, objects, piles of items, fires, pathfinding, and how
## weather and time act on things lying around. Action logic lives in ActionRules.

## The tide covered the reef the character stands on.
signal reef_covered_under_player
## The phone's messages are to be shown.
signal messages_requested
signal message(text: String)
## The search plane (docs/design/endings.md): heard coming, gone; someone saw a signal and the
## boat has come (the morning after).
signal plane_heard
signal plane_gone
signal rescued
## The raft left (an ending: raft_well, raft_barely, raft_lost, raft_lucky).
signal sailed(ending: String)
## Items in a place changed (a pile, the crate...): open windows refresh.
signal storage_changed
## An action asks to show what is kept on a hex (the crate, a pile).
signal window_requested(cell: Vector2i)
## The character looked closely at a hex.
signal observed(title: String, text: String)

const TERRAIN := {
	"grass": Vector2i(0, 0),
	"grass_dark": Vector2i(1, 0),
	"sand": Vector2i(2, 0),
	"water": Vector2i(3, 0),
	"dirt": Vector2i(4, 0),
	"stone": Vector2i(5, 0),
	"fresh_water": Vector2i(6, 0),
	"cliff": Vector2i(7, 0),
	"shallow": Vector2i(8, 0),
	"scrub": Vector2i(9, 0),
	"lagoon": Vector2i(10, 0),
	"reef": Vector2i(11, 0),
	"pools": Vector2i(12, 0),
	# The reef under the high tide: drawn only, the terrain stays "reef".
	"reef_covered": Vector2i(13, 0),
}
const IMPASSABLE_TERRAIN := ["water", "fresh_water", "cliff", "lagoon"]
## How many times longer a step onto these takes: wading, the reef, pushing through scrub.
const STEP_COST := {shallow = 2.0, reef = 2.0, scrub = 1.5}
## Swimming over the reef the tide has covered: only to get out of the water, slow.
const SWIM_COST := 3.0
## No hex: swimming out to the nearest land, wherever it is.
const NOWHERE := Vector2i(-100000, -100000)

## Heights are in half-levels: 0 ground, 1 a slope, 2 a plateau one level up, and so on.
## A step of one half-level is walkable. Mountains are ringed by cliff hexes (impassable rock)
## whose face looks down to the lower side (docs/design/heights.md).
const MAX_STEP := 1
## A hex raised at least this many half-levels above its neighbour counts as a mountain.
const MOUNTAIN_HEIGHT := 2

## Trees standing in front of the character turn see-through,
## so the character is never lost behind them.
const SEE_THROUGH_ALPHA := 0.45
const SEE_THROUGH_DEPTH := 40.0
const SEE_THROUGH_WIDTH := 18.0

## anchor: the pixel in the texture that stands on the hex centre.
const OBJECTS := {
	"tree": {texture = preload("res://art/placeholder/tree.png"), anchor = Vector2(12, 30), blocks = true},
	# A palm's trunk is thin: you can walk past it.
	"palm": {texture = preload("res://art/placeholder/palm.png"), anchor = Vector2(13, 34), blocks = true},
	# Pandanus (screw pine): a palm-like tree; for now the palm's picture, greener.
	"pandanus": {texture = preload("res://art/placeholder/palm.png"), anchor = Vector2(13, 34), tint = Color(0.75, 0.95, 0.6), blocks = true},
	# Stones lying around are small: you can walk over them.
	"rock": {texture = preload("res://art/placeholder/rock.png"), anchor = Vector2(6, 8)},
	"crate": {texture = preload("res://art/placeholder/crate.png"), anchor = Vector2(6, 9), storage = {big = 1, items = 12}},
	"suitcase": {texture = preload("res://art/placeholder/suitcase.png"), anchor = Vector2(7, 11), storage = {big = 0, items = 10}},
	"fireplace": {texture = preload("res://art/placeholder/fireplace.png"), anchor = Vector2(8, 10)},
	"lean_to": {texture = preload("res://art/placeholder/lean_to.png"), anchor = Vector2(15, 21), storage = {big = 4, items = 20}},
	# The raised hut (docs/design/shelter.md#raised-hut): about twice the lean-to's storage.
	"hut": {texture = preload("res://art/placeholder/raised_hut.png"), anchor = Vector2(15, 27), storage = {big = 8, items = 40}},
	"rain_catcher": {texture = preload("res://art/placeholder/rain_catcher.png"), anchor = Vector2(9, 12)},
	# Special places (docs/design/island.md).
	"cave": {texture = preload("res://art/placeholder/cave.png"), anchor = Vector2(10, 12), storage = {big = 2, items = 12}},
	"engine": {texture = preload("res://art/placeholder/engine.png"), anchor = Vector2(8, 10)},
	"hatch": {texture = preload("res://art/placeholder/hatch.png"), anchor = Vector2(7, 5)},
	"rum_barrels": {texture = preload("res://art/placeholder/rum_barrels.png"), anchor = Vector2(8, 7)},
	"statue": {texture = preload("res://art/placeholder/statue.png"), anchor = Vector2(7, 23)},
	"x_mark": {texture = preload("res://art/placeholder/x_mark.png"), anchor = Vector2(4, 4)},
	# The raft (docs/design/endings.md#the-raft): its supplies are its storage.
	"raft": {texture = preload("res://art/placeholder/raft_deck.png"), anchor = Vector2(13, 9), storage = {big = 2, items = 24}},
	# A drawing in the sand (its look set by its shape and how bold it is).
	"sand_drawing": {texture = preload("res://art/placeholder/sign_sos_faint.png"), anchor = Vector2(14, 6)},
	"castaway": {texture = preload("res://art/placeholder/castaway.png"), anchor = Vector2(6, 12)},
}
## Signs in the sand (docs/design/endings.md#signs-in-the-sand): what can be drawn, how much
## makes a sign bold (in stones; a log counts as LOG_AS_STONES), and the share the sea or a storm
## scatters.
## The raft: logs and ropes in its deck; water and food in days (33 water units a day, rations
## of 25 food); extra days at sea from a metal roof (rain) and a spear (fishing); a well-stocked
## raft carries this many days of each.
const RAFT_LOGS := 8
const RAFT_ROPES := 6
const RAFT_WATER_PER_DAY := 33.0
const RAFT_FOOD_PER_DAY := 25.0
const RAFT_METAL_ROOF_DAYS := 4.0
const RAFT_SPEAR_DAYS := 2.0
const RAFT_WATER_DAYS := 10
const RAFT_FOOD_DAYS := 7
const RAFT_PARTS := {
	sail = preload("res://art/placeholder/raft_sail.png"), oar = preload("res://art/placeholder/raft_oar.png"),
	leaves = preload("res://art/placeholder/raft_roof_leaves.png"), aluminium_sheet = preload("res://art/placeholder/raft_roof_metal.png"),
}
const SIGN_SHAPES := {sos = "SOS", help = "HELP", heart = "A heart", smiley = "A smiley", tally = "Tally marks"}
const SIGN_FULL := 30
const LOG_AS_STONES := 5
const SIGN_SCATTER := 0.3
const SIGN_LOOKS := {
	sos = [preload("res://art/placeholder/sign_sos_faint.png"), preload("res://art/placeholder/sign_sos_bold.png")],
	help = [preload("res://art/placeholder/sign_help_faint.png"), preload("res://art/placeholder/sign_help_bold.png")],
	heart = [preload("res://art/placeholder/sign_heart_faint.png"), preload("res://art/placeholder/sign_heart_bold.png")],
	smiley = [preload("res://art/placeholder/sign_smiley_faint.png"), preload("res://art/placeholder/sign_smiley_bold.png")],
	tally = [preload("res://art/placeholder/sign_tally_faint.png"), preload("res://art/placeholder/sign_tally_bold.png")],
}
## Seeing (docs/design/island.md): how far, in hexes, by day, at night with light, at night
## without; extra range per half-level of height (looking down from high ground); how far a lit
## fire shows at night (with the hexes around it).
const SIGHT_DAY := 3
const SIGHT_NIGHT_LIGHT := 2
const SIGHT_NIGHT_DARK := 1
const SIGHT_PER_HEIGHT := 1
const FIRE_SEEN_FROM := 6
## From the summit by day one sees this far.
const SUMMIT_VIEW := 35
## Step times in minutes (docs/design/island.md): onto known ground, and a step that opens new
## hexes; by day (or at night with light) and at night without light.
const STEP_KNOWN := 4.0
const STEP_UNKNOWN := 6.0
## Shifts the straight line into the fog a hair, so a line running exactly between two hexes
## always takes the same one.
const FOG_LINE_NUDGE := 1e-6
const STEP_KNOWN_DARK := 6.0
const STEP_UNKNOWN_DARK := 10.0
## The fog also covers this many hexes of open sea around the map.
const FOG_MARGIN := 14
## Unexplored hexes look like blank parchment; known ones out of sight are a little dimmed.
const FOG_UNSEEN := Color("cdbf9a")
const FOG_REMEMBERED := Color(0.05, 0.05, 0.15, 0.28)
const FOG_TILE_UNSEEN := Vector2i(0, 0)
const FOG_TILE_REMEMBERED := Vector2i(1, 0)
## Things in hexes known but out of sight.
const REMEMBERED_TINT := Color(0.8, 0.8, 0.85)
## Tides (docs/design/living_island.md): two a day, a low tide every TIDE_PERIOD minutes from
## FIRST_LOW_TIDE. The reef can be walked while the tide is below REEF_OPEN_BELOW (-1 low, 1
## high); above BEACH_FLOODED_ABOVE the sea covers the strip of beach next to it, and may take
## what was left there.
const TIDE_PERIOD := 745.0
const FIRST_LOW_TIDE := 600.0
const REEF_OPEN_BELOW := -0.3
const BEACH_FLOODED_ABOVE := 0.5
const WASH_AWAY_CHANCE := 0.5
## Dangers (docs/design/dangers.md). The reef shark moves through the lagoon every
## SHARK_MOVE_MINUTES; a fresh catch (raw fish carried) draws it to someone in the water within
## SHARK_SMELLS hexes; next to them it may bite (SHARK_BITE a minute: a deep wound).
const SHARK_MOVE_MINUTES := 15.0
const SHARK_SMELLS := 5
const SHARK_BITE := 0.004
const FRESH_CATCH := ["raw_fish", "raw_small_fish"]
## The rock pool on the plateau (docs/design/island.md): rain fills it, the sun takes from it
## (more in the dry season); a drink takes POOL_DRINK.
const POOL_MAX := 400.0
const POOL_START := 70.0
const POOL_RAIN := 40.0
const POOL_SUN := {dry = 4.0, wet = 1.5}
const POOL_DRINK := 25.0
## Things washing up (docs/design/island.md): the chance each day that something washes up, by
## day after the crash (many at first, then rarely); a storm brings STORM_WASHUPS more.
const WASHUP_CHANCE := [[3, 0.9], [7, 0.5], [99999, 0.15]]
const STORM_WASHUPS := 3
const WASHUP_FINDS := [
	[{id = "logs"}], [{id = "branches", count = 3}], [{id = "water_bottle"}],
	[{id = "rope"}], [{id = "cable"}], [{id = "coconut", count = 2}], [{id = "aluminium_sheet"}],
	[{id = "seat_belt"}], [{id = "logs"}, {id = "rope"}], [{id = "water_bottle"}, {id = "branches", count = 2}],
]
## A storm takes this much more from a shelter than the daily wear; things lying on the shore are
## scattered or washed away.
const SHELTER_STORM_WEAR := 6.0
## Body heat (docs/design/health.md): the midday sun in the open adds up to SUN_HEAT (in the shade
## 40% of it); work adds WORK_HEAT, hard work HARD_WORK_HEAT; standing in the water takes
## WATER_COOLS; a dry blanket wrapped around adds BLANKET_WARMS. Comfort is 50, the warning 75:
## only hard work in the midday sun without shade overheats.
const SUN_HEAT := 18.0
const WORK_HEAT := 3.0
const HARD_WORK_HEAT := 10.0
const WATER_COOLS := 12.0
const BLANKET_WARMS := 15.0
## Tall things: they give shade, a lean-to leans on them, they turn see-through in front of
## the character.
const TALL := ["tree", "palm", "pandanus"]
## Special places added to the map later: old saved games get them too.
const ADDED_LATER := ["statue"]
## Things built on a hex (docs/design/ui.md): walked through, used from the hex or next to it;
## nothing lies or is gathered on their hex.
const CONSTRUCTIONS := ["fireplace", "lean_to", "hut", "rain_catcher", "raft"]
## Shelters: rest, roof and dry storage. Built ones wear and can be repaired.
const SHELTERS := ["lean_to", "hut", "cave"]
const BUILT_SHELTERS := ["lean_to", "hut"]
const SHELTER_NAMES := {lean_to = "Lean-to", hut = "Raised hut", cave = "Cave"}
## A construction someone stands on (not inside it) is drawn see-through.
const CONSTRUCTION_SEE_THROUGH := 0.45
const FIRE_TEXTURE := preload("res://art/placeholder/fire.png")
const FIRE_ANCHOR := Vector2(8, 10)
## What lies on the ground looks like (docs/design/inventory.md):
## - one big thing: that thing; two or more of the same: a pile of three of them;
## - different big things: a big heap; only smaller things: a small heap;
## - big and smaller things together: the big look with a small heap next to it.
const PILE_LOOKS := {
	"heap": [preload("res://art/placeholder/pile.png"), Vector2(7, 8)],
	"big_heap": [preload("res://art/placeholder/big_heap.png"), Vector2(11, 12)],
}
## Big things with their own looks: [one, a pile of several].
const BIG_LOOKS := {
	"logs": [[preload("res://art/placeholder/log_single.png"), Vector2(8, 6)], [preload("res://art/placeholder/logs.png"), Vector2(9, 8)]],
	"aluminium_sheet": [[preload("res://art/placeholder/sheet_single.png"), Vector2(8, 6)], [preload("res://art/placeholder/sheets_pile.png"), Vector2(8, 8)]],
}
## Where the small heap lies when it shares a hex with big things.
const SIDE_HEAP_OFFSET := Vector2(9, 3)
## The fire's stages (docs/design/endings.md): how much fuel it holds (minutes of burning at the
## normal rate), how fast it burns, how much faster in rain, and its looks lit and out.
const FIRE_STAGES := {
	fire = {name = "Fire", out_name = "Fire spot", max_fuel = 180.0, burn = 1.0, rain = 4.0,
		lit = [preload("res://art/placeholder/fire_small.png"), 2, Vector2(8, 10)],
		out = [preload("res://art/placeholder/fire_spot.png"), 1, Vector2(8, 10)]},
	campfire = {name = "Campfire", out_name = "Campfire", max_fuel = 720.0, burn = 1.0, rain = 2.0,
		lit = [preload("res://art/placeholder/fire.png"), 2, Vector2(8, 10)],
		out = [preload("res://art/placeholder/fireplace.png"), 1, Vector2(8, 10)]},
	bonfire = {name = "Bonfire", out_name = "Campfire", max_fuel = 360.0, burn = 6.0, rain = 2.0,
		lit = [preload("res://art/placeholder/bonfire.png"), 2, Vector2(12, 21)],
		out = [preload("res://art/placeholder/fireplace.png"), 1, Vector2(8, 10)]},
}
## A fire counts as fed to the full from this share of what it holds.
const FIRE_FULL := 0.9
## A bonfire is seen at night from this much farther.
const BONFIRE_SEEN_FROM := 12
## Green leaves on a fire: thick white smoke for this long.
const SMOKE_MINUTES := 20.0
const SMOKE_TEXTURE := preload("res://art/placeholder/smoke.png")
const LEAN_TO_METAL := preload("res://art/placeholder/lean_to_metal.png")
## A shelter loses this much condition per game day; three times as much in rain.
const SHELTER_WEAR_PER_DAY := 4.0
const SHELTER_RAIN_WEAR := 3.0
## Rest recovers faster in shade, more in a shelter, most on bedding (docs/design/actions.md).
const SHADE_REST_BONUS := 1.25
const SHELTER_REST_BONUS := 1.5
## The raised hut: rest better still (bedding too), warmer at night, wears half as fast, and a
## storm wears it only like rain.
const HUT_REST := 1.2
const HUT_NIGHT_WARMTH := 6.0
const HUT_WEAR := 0.5
## Bedding: how comfortable it is, how fast it wears (percent per day), and what it takes.
const BEDDING := {
	"grass": {name = "grass bedding", rest_bonus = 2.0, wear_per_day = 25.0, item = "tinder", count = 5},
	"leaves": {name = "leaf bedding", rest_bonus = 1.75, wear_per_day = 8.0, item = "leaves", count = 6},
}
## Wetness (docs/design/inventory.md): in the rain dry things get damp after RAIN_TO_DAMP
## game minutes and soaked after RAIN_TO_SOAKED more. Drying goes back one level at a time:
## minutes per level next to a fire, in the sun, in the open air without sun (night, shade),
## and inside a lean-to while it rains.
const RAIN_TO_DAMP := 30.0
const RAIN_TO_SOAKED := 120.0
const DRY_PER_LEVEL := {fire = 30.0, sun = 90.0, air = 180.0, shelter = 240.0}

## Coconuts (docs/design/discoveries.md): a palm ripens one every PALM_GROW_DAYS up to
## PALM_MAX in its crown. Now and then one falls: somewhere on the island, every
## FALL_MIN_DAYS to FALL_MAX_DAYS.
const PALM_MAX := 4
const PALM_START := 3
const PALM_GROW_DAYS := 3.0
const FALL_MIN_DAYS := 2.0
const FALL_MAX_DAYS := 4.0
## How close a falling coconut is heard, in hexes.
const FALL_HEARD := 5
## Food on the shore: how much a hex holds at most and how many hours one more takes to
## come back. Crabs live on the beach by the water, shellfish in the sea along rocky shores,
## fish in the shallow water along any shore.
const RESOURCES := {
	crabs = {max = 3, regrow_hours = 12.0},
	# Dead branches under a tree, leaves within reach of a palm or pandanus (docs/design/living_island.md).
	branches = {max = 6, regrow_hours = 24.0},
	leaves = {max = 8, regrow_hours = 18.0},
	# Wild plants (foraging).
	ginger = {max = 2, regrow_hours = 96.0},
	pandanus_fruit = {max = 1, regrow_hours = 120.0},
	# Animals: coconut crabs in burrows near the coast (out at night), eggs on the bird cliffs.
	coconut_crab = {max = 1, regrow_hours = 72.0},
	eggs = {max = 4, regrow_hours = 48.0},
	shellfish = {max = 3, regrow_hours = 24.0},
	fish = {max = 2, regrow_hours = 12.0},
	small_fish = {max = 4, regrow_hours = 6.0},
}

## A rain catcher holds up to CATCHER_MAX water, gains CATCHER_RAIN an hour in rain and
## loses CATCHER_SUN an hour to the sun.
const CATCHER_MAX := 150.0
const CATCHER_RAIN := 40.0
const CATCHER_SUN := 3.0

const SEA_COLOR := Color(0.165, 0.353, 0.627)
const RAIN_TINT := Color(0.72, 0.78, 0.88)

## Daylight tint over 24 hours: [hour, colour].
## The light over the day, around the sun (GameClock.SUNRISE / SUNSET): night blue, warm at
## sunrise and sunset, white in the day.
const NIGHT_LIGHT := Color(0.32, 0.36, 0.58)
const DAYLIGHT := [
	[0.0, NIGHT_LIGHT],
	[GameClock.SUNRISE - 1.5, NIGHT_LIGHT],
	[GameClock.SUNRISE, Color(1.0, 0.78, 0.66)],
	[GameClock.SUNRISE + 2.0, Color(1, 1, 1)],
	[GameClock.SUNSET - 1.5, Color(1, 1, 1)],
	[GameClock.SUNSET, Color(1.0, 0.72, 0.56)],
	[GameClock.SUNSET + 1.5, NIGHT_LIGHT],
	[24.0, NIGHT_LIGHT],
]

@export_file("*.json") var map_path := "res://data/maps/island.json"

var player: Character
var rules := ActionRules.new(self)
## Chance that untreated fresh water makes you sick.
var water_risk := 0.25

var _terrain := {}
## One object per hex (tree, crate, fireplace...), excluding piles.
var _objects := {}
var _piles := {}
var _washups := []
## Shore food taken from hexes: {cell: {kind: {left, at}}}; hexes not listed are full.
var _resources := {}
## Game minute when the next coconut falls.
var _next_fall := -1.0
var _rng := RandomNumberGenerator.new()
var _map_signature := ""
## Trees, for turning them see-through.
var _tall: Array[Node2D] = []
## Height of each hex in half-levels (only hexes above the ground are stored).
var _heights := {}
var _astar := HexAStar.new()

@onready var _ground: TileMapLayer = $Ground
## Every hex ever seen, and the hexes in sight now: {cell: true}.
var _seen := {}
var _visible := {}
var _fog: TileMapLayer
var animals: Animals
## Debug tools (debug builds only), shown in the Body tab: {label: Callable}. Steps add their own.
var debug_tools := {}
## A game just started (no save loaded).
var new_game := false
## Half-done work (docs/design/interruptions.md): {work key: {minutes, at}}.
var work_done := {}
## Half-done work is forgotten after this many game minutes.
const WORK_KEPT_MINUTES := 1440.0
var _blueprint: Sprite2D
var _places := {}
## The tide now: whether the reef shows, and the strip of beach the high tide covers.
var _reef_open := false
var _beach_flooded := false
var _flood_strip: Array[Vector2i] = []
var _flooded := {}
## Water in the rock pool, and the next day to see whether something washes up.
var pool_water := POOL_START
var _washup_day := 1
## The reef shark: where it swims, the water it keeps to, and time towards its next move.
var shark := Vector2i(-9999, -9999)
var _shark_water: Array[Vector2i] = []
var _shark_wait := 0.0
@onready var _marker: Sprite2D = $Marker
var _main_icon: ActionBubble
@onready var _things: Node2D = $Objects
@onready var _daylight: CanvasModulate = $Daylight


func _ready() -> void:
	_rng.randomize()
	_load_map(map_path, SaveGame.load_data())
	_build_paths()
	$Cliffs.build(self)
	GameClock.ticked.connect(_on_ticked)
	Weather.storm_changed.connect(_on_storm)
	Weather.season_changed.connect(_on_season)
	# The animals that are seen move among the things standing on the hexes.
	animals = Animals.new()
	animals.world = self
	_things.add_child(animals)
	# The fog goes over the ground and the cliffs, under the things standing on the hexes.
	_make_fog()
	GameClock.ticked.connect(func(_m: float) -> void: update_sight())
	update_sight.call_deferred()
	Weather.changed.connect(func(_r: bool) -> void: _update_daylight())
	_update_daylight()


func _process(_delta: float) -> void:
	if player == null:
		return
	for t in _tall:
		if not is_instance_valid(t):
			continue
		var d := t.position - player.position
		var covers: bool = d.y > 0.0 and d.y <= SEE_THROUGH_DEPTH and absf(d.x) <= SEE_THROUGH_WIDTH
		t.modulate.a = SEE_THROUGH_ALPHA if covers else 1.0
	# Inside a construction (sleeping in the lean-to) the character can't be seen and the
	# construction is solid; standing on it otherwise, the construction is see-through.
	var inside := false
	for cell: Vector2i in _objects:
		var obj: MapObject = _objects[cell]
		if obj.type in CONSTRUCTIONS:
			var here := player.cell == cell
			inside = inside or (here and is_inside(player, obj))
			obj.modulate.a = CONSTRUCTION_SEE_THROUGH if here and not is_inside(player, obj) else 1.0
	# Only the character's own picture: the bubble over it still says what they are doing.
	player.self_modulate.a = 0.0 if inside else 1.0


func is_construction(cell: Vector2i) -> bool:
	var obj := object_at(cell)
	return obj != null and obj.type in CONSTRUCTIONS


## Inside a construction: resting or sleeping in the lean-to.
func is_inside(character: Character, obj: MapObject) -> bool:
	return obj.type in SHELTERS and character.cell == position_to_cell(obj.position) 		and character.current_action() in ["rest", "sleep"]


func _draw() -> void:
	draw_rect(Rect2(-10000, -10000, 20000, 20000), SEA_COLOR)


# --- Seeing ---------------------------------------------------------------------

## The share of the land seen so far, 0..1 (for the end screen).
func explored_share() -> float:
	var land := 0
	var seen := 0
	for cell: Vector2i in _terrain:
		if not _is_sea(cell):
			land += 1
			if _seen.has(cell):
				seen += 1
	return float(seen) / maxf(1.0, float(land))


func is_seen(cell: Vector2i) -> bool:
	return _seen.has(cell)


func in_sight(cell: Vector2i) -> bool:
	return _visible.has(cell)


## Light to see by at night: a lit fire right here or next to the character, or a burning torch or
## the phone's flashlight in hand.
func has_light(character: Character) -> bool:
	if lit_fire_near(character.cell) != null:
		return true
	for s in character.inventory.slots.hands:
		if s is Dictionary and (float(s.data.get("lit", 0.0)) > 0.0 or s.data.get("light", false)):
			return true
	return false


## How far one sees from a hex now: by day or night, with or without light, and from how high.
func sight_radius(from: Vector2i, lit: bool) -> int:
	# The summit: the view over much of the island (by day).
	if _places.has("summit") and from == place("summit") and GameClock.is_daylight():
		return SUMMIT_VIEW
	var r := SIGHT_DAY if GameClock.is_daylight() else (SIGHT_NIGHT_LIGHT if lit else SIGHT_NIGHT_DARK)
	return r + height(from) * SIGHT_PER_HEIGHT


## The hexes seen from a hex: within range and in line of sight. Trees and cliffs above the eye
## block the view past them (the first tree is seen). At night lit fires show from further away.
func sight_from(from: Vector2i, lit: bool) -> Dictionary:
	var result := {from: true}
	# The open sea beyond the map is seen too (the fog covers a margin around the map).
	for cell in HexAStar.within(from, sight_radius(from, lit)):
		if _in_line_of_sight(from, cell):
			result[cell] = true
	_add_sea_view(from, result)
	if not GameClock.is_daylight():
		for cell: Vector2i in _objects:
			var obj: MapObject = _objects[cell]
			if obj.type == "fireplace" and obj.fuel > 0.0 \
					and hex_distance(from, cell) <= (BONFIRE_SEEN_FROM if fire_stage(obj) == "bonfire" else FIRE_SEEN_FROM) \
					and _in_line_of_sight(from, cell):
				result[cell] = true
				for n in neighbors(cell):
					result[n] = true
	return result


## By day, standing at the water's edge, one sees across the sea to the horizon: in each direction
## where the next hex is water, a band three hexes wide (the straight line and the two beside it)
## out to the edge of the map, water only (land stops it).
func _add_sea_view(from: Vector2i, result: Dictionary) -> void:
	if not GameClock.is_daylight() or _is_sea(from):
		return
	var area := _ground.get_used_rect().grow(FOG_MARGIN)
	for i in 6:
		var direction: Vector3i = HexAStar.DIRECTIONS[i]
		if not _is_sea(HexAStar.step(from, direction)):
			continue
		var sides := [from, HexAStar.step(from, HexAStar.DIRECTIONS[(i + 5) % 6]),
			HexAStar.step(from, HexAStar.DIRECTIONS[(i + 1) % 6])]
		for start: Vector2i in sides:
			var cell := start
			while true:
				cell = HexAStar.step(cell, direction)
				if not area.has_point(cell) or not _is_sea(cell):
					break
				result[cell] = true


## Open water (beyond the map's edge too).
func _is_sea(cell: Vector2i) -> bool:
	return not _terrain.has(cell) or _terrain[cell] in ["water", "shallow", "lagoon", "reef"]


func _in_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	for nudge: float in [1e-4, -1e-4]:
		var clear := true
		var path := HexAStar.line(from, to, nudge)
		for i in range(1, path.size() - 1):
			if _blocks_sight(path[i], height(from), i == path.size() - 2):
				clear = false
				break
		if clear:
			return true
	return false


## A tree, dense scrub, or ground higher than the eye (a cliff seen from below) hides what is
## behind it. A tree or scrub hides only what is beyond the hex right behind it (`just_before`:
## the target is that hex), so the ground just behind a tree shows.
func _blocks_sight(cell: Vector2i, eye: int, just_before := false) -> bool:
	if height(cell) > eye:
		return true
	if height(cell) < eye or just_before:
		return false
	var obj := object_at(cell)
	return terrain_at(cell) == "scrub" or (obj != null and obj.type == "tree")


## Marks a hex as known on the map (a map read, a place heard of).
func mark_seen(cell: Vector2i) -> void:
	_seen[cell] = true
	_open_path_point(cell)
	_fog_cell(cell)
	_show_known()


## Looks around from where the character stands: what is in sight now, and the map of what has
## been seen grows.
func update_sight() -> void:
	if player == null:
		return
	var now := sight_from(player.cell, has_light(player))
	if now == _visible:
		return
	var before := _visible
	_visible = now
	if _places.has("summit") and player.cell == place("summit") and not player.practice.has("summit") and GameClock.is_daylight():
		player.practice["summit"] = 1
		message.emit("From the summit you see far across the island: the forest, the lagoon and the reef, the islet beyond.")
		player.knowledge.notice(["place:summit"])
	for cell: Vector2i in now:
		_seen[cell] = true
		_open_path_point(cell)
		# Seeing wild ginger is half of the idea of ginger tea.
		if not player.practice.has("seen_ginger") and resource_max(cell, "ginger") > 0:
			player.practice["seen_ginger"] = 1
			player.knowledge.notice(["resource:ginger"])
			player.knowledge.check(player, self)
	# Only the hexes that came into sight or went out of it change their fog.
	for cell: Vector2i in before:
		if not now.has(cell):
			_fog_cell(cell)
	for cell: Vector2i in now:
		if not before.has(cell):
			_fog_cell(cell)
	_show_known()


## Things show in known hexes only; out of sight they are dimmed. A pile shows once it has been
## seen (washed-up things are found by seeing them).
func _show_known() -> void:
	for cell: Vector2i in _objects:
		var obj: MapObject = _objects[cell]
		obj.visible = _seen.has(cell)
		obj.self_modulate = Color.WHITE if _visible.has(cell) else REMEMBERED_TINT
	for cell: Vector2i in _piles:
		var pile: MapObject = _piles[cell]
		if _visible.has(cell):
			pile.known = true
		pile.visible = pile.known
		pile.self_modulate = Color.WHITE if _visible.has(cell) else REMEMBERED_TINT



## How long a step onto a hex takes: longer onto ground that opens new hexes, and at night
## without light.
func step_minutes(character: Character, to: Vector2i) -> float:
	var lit := GameClock.is_daylight() or has_light(character)
	var unknown := false
	for cell: Vector2i in sight_from(to, lit):
		if not _seen.has(cell):
			unknown = true
			break
	if unknown:
		return STEP_UNKNOWN if lit else STEP_UNKNOWN_DARK
	return STEP_KNOWN if lit else STEP_KNOWN_DARK


## The fog, a tile layer over the ground and the cliffs and under the things on the hexes:
## unexplored hexes as blank parchment, known ones out of sight a little dimmed. Only the hexes
## whose state changes are redrawn, so a step costs almost nothing.
func _make_fog() -> void:
	_fog = TileMapLayer.new()
	var tiles := TileSet.new()
	tiles.tile_shape = _ground.tile_set.tile_shape
	tiles.tile_offset_axis = _ground.tile_set.tile_offset_axis
	tiles.tile_size = _ground.tile_set.tile_size
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(_fog_image())
	source.texture_region_size = Vector2i(32, 22)
	source.create_tile(FOG_TILE_UNSEEN)
	source.create_tile(FOG_TILE_REMEMBERED)
	tiles.add_source(source, 0)
	_fog.tile_set = tiles
	add_child(_fog)
	move_child(_fog, _things.get_index())
	var area := _ground.get_used_rect().grow(FOG_MARGIN)
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			_fog_cell(Vector2i(x, y))


## The two fog tiles, shaped like the ground's tiles (a 32 x 16 hex 3 pixels down, and its side
## 3 pixels deeper): parchment, and a see-through shade.
static func _fog_image() -> Image:
	var img := Image.create(64, 22, false, Image.FORMAT_RGBA8)
	for tile: int in 2:
		var color: Color = FOG_UNSEEN if tile == 0 else FOG_REMEMBERED
		# A pixel larger all round than the ground's hex, so neighbouring fog tiles leave no gaps.
		for oy: int in [3, 6]:
			for r in range(-1, 17):
				var half: int = mini(16, 9 + mini(clampi(r, 0, 15), 15 - clampi(r, 0, 15)))
				for x in range(16 - half, 16 + half):
					var y := oy + r
					if y >= 0 and y < 22:
						img.set_pixel(tile * 32 + x, y, color)
	return img


## Shows one hex's fog as it is now.
func _fog_cell(cell: Vector2i) -> void:
	if _fog == null:
		return
	if not _seen.has(cell):
		_fog.set_cell(cell, 0, FOG_TILE_UNSEEN)
	elif not _visible.has(cell):
		_fog.set_cell(cell, 0, FOG_TILE_REMEMBERED)
	else:
		_fog.erase_cell(cell)


# --- Geometry -------------------------------------------------------------

func cell_to_position(cell: Vector2i) -> Vector2:
	return _ground.map_to_local(cell)


## Height of a hex in half-levels.
func height(cell: Vector2i) -> int:
	return _heights.get(cell, 0)


## Whether one can step between two neighbouring hexes (not up or down a cliff).
func can_step(a: Vector2i, b: Vector2i) -> bool:
	return absi(height(a) - height(b)) <= MAX_STEP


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


## The same hex or a neighbouring one that can be reached. A cliff can be touched from
## any side; anything else needs a walkable step.
func is_near(a: Vector2i, b: Vector2i) -> bool:
	return a == b or (b in neighbors(a) and (can_step(a, b) or terrain_at(b) == "cliff"))


func terrain_at(cell: Vector2i) -> String:
	if _flooded.has(cell):
		return "shallow"
	return _terrain.get(cell, "")


# --- Tides ----------------------------------------------------------------------

## The sea level from -1 (low tide) to 1 (high tide).
func tide_level() -> float:
	return -cos(TAU * (GameClock.minutes - FIRST_LOW_TIDE) / TIDE_PERIOD)


func tide_rising() -> bool:
	return sin(TAU * (GameClock.minutes - FIRST_LOW_TIDE) / TIDE_PERIOD) > 0.0


func reef_open() -> bool:
	return _reef_open


## What one sees of the tide looking at the sea.
func tide_text() -> String:
	var level := tide_level()
	var state := "It's low tide." if level < -0.6 else ("It's high tide." if level > 0.6 else "The tide is " + ("coming in." if tide_rising() else "going out."))
	return state + (" The reef shows above the water." if _reef_open else "")


## Follows the sea: the reef opens and closes, the high tide covers the strip of beach and
## may take what lies there.
func _update_tide() -> void:
	var level := tide_level()
	var open := level < REEF_OPEN_BELOW
	if open != _reef_open:
		_reef_open = open
		for cell: Vector2i in _terrain:
			if _terrain[cell] == "reef":
				_ground.set_cell(cell, 0, TERRAIN["reef" if open else "reef_covered"])
				_update_path_point(cell)
		if not open and player != null and is_covered_reef(player.cell):
			reef_covered_under_player.emit()
	var flooded := level > BEACH_FLOODED_ABOVE
	if flooded != _beach_flooded:
		_beach_flooded = flooded
		for cell in _flood_strip:
			if flooded:
				_flooded[cell] = true
				_wash_away(cell)
				_flood_sign(cell)
			else:
				_flooded.erase(cell)
			_ground.set_cell(cell, 0, TERRAIN[terrain_at(cell)])
			_update_path_point(cell)


## The high tide takes some of what lies on a flooded hex.
func _wash_away(cell: Vector2i) -> void:
	var pile := pile_at(cell)
	if pile == null:
		return
	var taken: Array[String] = []
	for s: Dictionary in pile.storage.stacks.duplicate():
		if _rng.randf() < WASH_AWAY_CHANCE:
			taken.append(Data.item(s.id).name.to_lower())
			s.count = 0
	pile.storage.prune()
	if not taken.is_empty() and in_sight(cell):
		message.emit("The tide took the %s." % " and the ".join(taken))


## The strip of beach the high tide covers: sand next to the sea (not the islet).
func _find_flood_strip() -> void:
	var islet: Array = place("islet") if _places.has("islet") else []
	for cell: Vector2i in _terrain:
		if _terrain[cell] == "sand" and cell not in islet \
				and neighbors(cell).any(func(n: Vector2i) -> bool: return _terrain.get(n, "") in ["shallow", "water"]):
			_flood_strip.append(cell)


func object_at(cell: Vector2i) -> MapObject:
	return _objects.get(cell)


func pile_at(cell: Vector2i) -> MapObject:
	return _piles.get(cell)


func is_passable(cell: Vector2i) -> bool:
	if not _terrain.has(cell) or _terrain[cell] in IMPASSABLE_TERRAIN:
		return false
	# The reef is under the sea except at low tide.
	if _terrain[cell] == "reef" and not _reef_open:
		return false
	var obj := object_at(cell)
	return obj == null or not OBJECTS[obj.type].get("blocks", false)


## The reef under the high tide: no walking onto it, only swimming off it.
func is_covered_reef(cell: Vector2i) -> bool:
	return terrain_at(cell) == "reef" and not _reef_open


## How many times longer a step onto this hex takes (wading is slow).
func step_cost(cell: Vector2i) -> float:
	if is_covered_reef(cell):
		return SWIM_COST
	return float(STEP_COST.get(terrain_at(cell), 1.0))


## A tree or a palm on this hex or next to it gives shade.
func has_shade(cell: Vector2i) -> bool:
	for c in [cell] + neighbors(cell):
		var obj := object_at(c)
		if obj and obj.type in TALL:
			return true
	return false


## Steps between two hexes, ignoring what is in the way.
func hex_distance(a: Vector2i, b: Vector2i) -> int:
	return HexAStar.steps(a, b)


## What walking a path costs, in plain steps (wading counts more).
func path_cost(path: Array[Vector2i]) -> float:
	var cost := 0.0
	for cell in path:
		cost += step_cost(cell)
	return cost


# --- Shore food ---------------------------------------------------------------

## How much of a kind of food a hex can hold (0: none lives there).
func resource_max(cell: Vector2i, kind: String) -> int:
	# Nothing is gathered on a construction's hex.
	if is_construction(cell):
		return 0
	var t := terrain_at(cell)
	var near_water := false
	var near_land := false
	var near_rocks := false
	for n in neighbors(cell):
		var nt := terrain_at(n)
		if nt in ["water", "shallow"]:
			near_water = true
		elif not nt.is_empty():
			near_land = true
			var obj := object_at(n)
			if nt in ["stone", "cliff"] or (obj and obj.type == "rock"):
				near_rocks = true
	match kind:
		"branches":
			var tree := object_at(cell)
			return RESOURCES.branches.max if tree and tree.type == "tree" else 0
		"leaves":
			var palm := object_at(cell)
			return RESOURCES.leaves.max if palm and palm.type in ["palm", "pandanus"] else 0
		"pandanus_fruit":
			var pandanus := object_at(cell)
			return RESOURCES.pandanus_fruit.max if pandanus and pandanus.type == "pandanus" else 0
		"ginger":
			return RESOURCES.ginger.max if ginger_grows(cell) else 0
		"coconut_crab":
			# Burrows on open ground near the coast under palms, here and there.
			if object_at(cell) != null or t not in ["sand", "grass"] or posmod(cell.x * 5 + cell.y * 11, 5) != 0:
				return 0
			var palms := neighbors(cell).any(func(n: Vector2i) -> bool:
				var o := object_at(n)
				return o != null and o.type == "palm")
			return RESOURCES.coconut_crab.max if palms else 0
		"eggs":
			var cliffs = place("bird_cliffs")
			return RESOURCES.eggs.max if cliffs is Array and cell in cliffs else 0
		"crabs":
			# On open beach, or under a palm (the extra beside the palm); never where something else
			# stands (the crate, the suitcase...): one main thing per hex.
			var here := object_at(cell)
			if here != null and here.type != "palm":
				return 0
			return RESOURCES.crabs.max if t == "sand" and near_water else 0
		"shellfish":
			if t in ["pools", "reef"]:
				return RESOURCES.shellfish.max
			return RESOURCES.shellfish.max if t == "shallow" and near_rocks else 0
		"fish", "small_fish":
			# The lagoon is full of fish (speared from its edge).
			if t == "lagoon":
				return RESOURCES[kind].max if kind == "fish" else 0
			# One kind of catch per hex: shellfish by rocky shores, else fish or small fish.
			if t != "shallow" or not near_land or near_rocks:
				return 0
			return RESOURCES[kind].max if catch_kind(cell) == kind else 0
	return 0


## Which fish a shallow hex away from rocks has: mostly fish, every third one small fish.
static func catch_kind(cell: Vector2i) -> String:
	return "small_fish" if posmod(cell.x + 2 * cell.y, 3) == 0 else "fish"


# --- Dangers -------------------------------------------------------------------

func in_water(character: Character) -> bool:
	return terrain_at(character.cell) in ["shallow", "reef"]


func carries_fresh_catch(character: Character) -> bool:
	return FRESH_CATCH.any(func(id: String) -> bool: return character.inventory.count(id) > 0)


## The shark is right next to the character, who is in the water.
func shark_near(character: Character) -> bool:
	return shark.x != -9999 and in_water(character) and hex_distance(shark, character.cell) <= 1


## The shark swims about the lagoon; a fresh catch carried in the water draws it closer, and
## next to the one carrying it, it may bite.
func _move_shark(minutes: float) -> void:
	if _shark_water.is_empty():
		for cell: Vector2i in _terrain:
			if _terrain[cell] == "lagoon" or (_terrain[cell] == "shallow" and neighbors(cell).any(
					func(n: Vector2i) -> bool: return _terrain.get(n, "") == "lagoon")):
				_shark_water.append(cell)
		if _shark_water.is_empty():
			return
		shark = _shark_water[_rng.randi() % _shark_water.size()]
	_shark_wait -= minutes
	var drawn := player != null and in_water(player) and carries_fresh_catch(player) \
		and hex_distance(shark, player.cell) <= SHARK_SMELLS
	if _shark_wait <= 0.0:
		_shark_wait = SHARK_MOVE_MINUTES
		var ways := neighbors(shark).filter(func(n: Vector2i) -> bool: return n in _shark_water)
		if not ways.is_empty():
			if drawn:
				ways.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return hex_distance(a, player.cell) < hex_distance(b, player.cell))
				shark = ways[0]
			else:
				shark = ways[_rng.randi() % ways.size()]
	if drawn and hex_distance(shark, player.cell) <= 1:
		if _rng.randf() < 1.0 - pow(1.0 - SHARK_BITE, minutes):
			var c := player.body.add_condition("deep_wound", ["left leg", "right leg"][_rng.randi() % 2])
			message.emit("The shark lunges for your catch and bites your %s!" % c.location)
			player.knowledge.notice(["danger:shark"])


## Sea snakes rest on the rocky shore at night: on some of the tide pools and rocky coast.
func sea_snake_rests(cell: Vector2i) -> bool:
	if GameClock.is_daylight() or terrain_at(cell) not in ["pools", "stone"] or posmod(cell.x * 3 + cell.y * 5, 3) != 0:
		return false
	return neighbors(cell).any(func(n: Vector2i) -> bool: return _terrain.get(n, "") in ["shallow", "water"])


# --- Weather: the pool, storms, things washing up ---------------------------------------

func _fill_pool(minutes: float) -> void:
	var hours := minutes / 60.0
	if Weather.raining:
		pool_water = minf(POOL_MAX, pool_water + POOL_RAIN * hours)
	elif GameClock.is_daylight():
		pool_water = maxf(0.0, pool_water - float(POOL_SUN[Weather.season()]) * hours)


func _on_storm(state: String) -> void:
	match state:
		"warning":
			message.emit("The sky darkens in the south-east and the wind rises: a storm is coming.")
		"storm":
			message.emit("The storm breaks: wind and heavy rain.")
			_storm_hits()
		"over":
			message.emit("The storm has passed.")
			for i in STORM_WASHUPS:
				_wash_up()


## The storm puts out fires (a lean-to next to one shelters it) and scatters what lies on the
## shore.
func _storm_hits() -> void:
	for cell: Vector2i in _objects:
		var obj: MapObject = _objects[cell]
		if obj.type == "fireplace" and obj.fuel > 0.0 \
				and not neighbors(cell).any(func(n: Vector2i) -> bool: return shelter_at(n) != null):
			fire_out(obj)
	for cell: Vector2i in _piles.keys():
		if _terrain.get(cell, "") == "sand" and neighbors(cell).any(func(n: Vector2i) -> bool: return _terrain.get(n, "") in ["shallow", "water"]):
			_wash_away(cell)


func _on_season(season: String) -> void:
	if season == "wet":
		message.emit("The wet season has come: rain more often now, and storms.")


## Once a day, maybe something washes up on the shore, mostly on the windward driftwood beach.
## It is found by seeing it.
func _daily_washups() -> void:
	if GameClock.day() < _washup_day:
		return
	_washup_day = GameClock.day() + 1
	for step: Array in WASHUP_CHANCE:
		if GameClock.day() <= int(step[0]):
			if _rng.randf() < float(step[1]):
				_wash_up()
			return


func _wash_up() -> void:
	var beach = place("driftwood")
	if not (beach is Array) or beach.is_empty():
		return
	var cell: Vector2i = beach[_rng.randi() % beach.size()]
	for item: Dictionary in WASHUP_FINDS[_rng.randi() % WASHUP_FINDS.size()]:
		drop(cell, Data.stack(item.id, int(item.get("count", 1))))
	if in_sight(cell):
		message.emit("Something washed up on the shore.")
	_show_known()


## Wild ginger grows here and there in the shade: an open hex of dry forest or scrub next to
## trees (about one such hex in four).
func ginger_grows(cell: Vector2i) -> bool:
	if object_at(cell) != null or terrain_at(cell) not in ["grass_dark", "scrub"]:
		return false
	if posmod(cell.x * 7 + cell.y * 3, 4) != 0:
		return false
	return neighbors(cell).any(func(n: Vector2i) -> bool:
		var obj := object_at(n)
		return obj != null and obj.type == "tree")


## How much is there now: what was left, plus what came back since.
func resource_left(cell: Vector2i, kind: String) -> int:
	var most := resource_max(cell, kind)
	var taken: Dictionary = _resources.get(cell, {}).get(kind, {})
	if most == 0 or taken.is_empty():
		return most
	var hours := (GameClock.minutes - float(taken.at)) / 60.0
	return mini(most, int(taken.left) + int(hours / float(RESOURCES[kind].regrow_hours)))


## Takes up to `amount`; returns how many were taken.
func take_resource(cell: Vector2i, kind: String, amount: int) -> int:
	var left := resource_left(cell, kind)
	var n := mini(amount, left)
	if n > 0:
		if not _resources.has(cell):
			_resources[cell] = {}
		_resources[cell][kind] = {left = left - n, at = GameClock.minutes}
	return n


## A shelter on the hex: a lean-to, or the cave.
func shelter_at(cell: Vector2i) -> MapObject:
	var obj := object_at(cell)
	return obj if obj and obj.type in SHELTERS else null


## A lean-to leans on a tree, or on the face of a cliff: at its foot, below it.
func has_shelter_support(cell: Vector2i) -> bool:
	for c in neighbors(cell):
		var obj := object_at(c)
		if obj and obj.type in TALL:
			return true
		if is_cliff_face(c, cell):
			return true
	return false


## The cliff at `cliff` shows its face towards `cell`: the cell is below it.
func is_cliff_face(cliff: Vector2i, cell: Vector2i) -> bool:
	return terrain_at(cliff) == "cliff" and terrain_at(cell) != "cliff" and height(cell) < height(cliff)


## For drawing: every cliff hex with the neighbours its face looks down to and the
## neighbours its top joins. [{cell, face: [cells], top: [cells]}]
func cliff_sides() -> Array:
	var result := []
	for cell: Vector2i in _terrain:
		if terrain_at(cell) != "cliff":
			continue
		var face: Array[Vector2i] = []
		var top: Array[Vector2i] = []
		for side in neighbors(cell):
			if not _terrain.has(side) or terrain_at(side) == "cliff":
				continue
			if height(side) < height(cell):
				face.append(side)
			else:
				top.append(side)
		result.append({cell = cell, face = face, top = top})
	return result


## The rocky hexes on top of a mountain (drawn as rock like the cliffs; a spring or other
## terrain up there keeps its own tile).
func plateau_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell: Vector2i in _heights:
		if is_mountain(cell) and terrain_at(cell) == "stone":
			result.append(cell)
	return result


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
## `live`: with what can only be seen right now (a fire's hours left, the water in a rain
## catcher, a lean-to's state); without it, just what the hex is (for hexes out of sight).
func describe(cell: Vector2i, live := true) -> String:
	if not is_seen(cell):
		return "Unexplored"
	var obj := object_at(cell)
	if obj and obj.type == "fireplace":
		return fire_name(obj, live)
	if not live and obj and obj.type in ["rain_catcher", "lean_to", "hut"]:
		return {rain_catcher = "Rain catcher", lean_to = "Lean-to", hut = "Raised hut"}[obj.type]
	if obj and obj.type == "rain_catcher":
		return "Rain catcher  ·  %s" % ("empty" if obj.water < 1.0 else "%d water" % floori(obj.water))
	if obj and obj.type in BUILT_SHELTERS:
		var text := "%s  ·  %d%%" % [SHELTER_NAMES[obj.type], roundi(obj.durability)]
		if not obj.bedding.is_empty():
			text += "  ·  %s" % BEDDING[obj.bedding].name
		return text
	if obj and obj.type == "palm":
		return "Coconut palm"
	if obj and obj.type == "sand_drawing":
		return sign_name(obj)
	if obj and obj.type == "raft":
		return "Raft" if raft_part(obj, "deck") else "Raft  ·  deck %d%%" % roundi(100.0 * _deck_share(obj))
	var key: String = obj.type if obj else terrain_at(cell)
	if key == "water":
		key = "sea"
	elif key == "shallow":
		key = "shallow_water"
	elif key.is_empty() and pile_at(cell):
		key = "pile"
	var text := key.replace("_", " ")
	text = text.left(1).to_upper() + text.substr(1)
	if key == "cliff":
		return text
	if is_mountain(cell):
		return "Mountain  ·  " + text.to_lower()
	if height(cell) > 0:
		return "Slope  ·  " + text.to_lower()
	return text


## What looking closely at a hex tells: the terrain, what stands and lies there, and its state.
func observe(cell: Vector2i) -> String:
	var texts: Array[String] = []
	var d := Data.descriptions
	var obj := object_at(cell)
	if obj:
		# The statue without its papyrus.
		var key := obj.type + ("_empty" if obj.type == "statue" and obj.used else "")
		if obj.type == "fireplace" and fire_stage(obj) != "campfire":
			key = {fire = "fire_spot", bonfire = "bonfire"}[fire_stage(obj)]
		texts.append(d.objects.get(key, ""))
		if obj.type == "fireplace":
			var left := fire_minutes_left(obj)
			if obj.fuel <= 0.0:
				texts.append("No fire burns in it.")
			elif left < 60.0:
				texts.append("It will burn about %d more minutes." % ceili(left))
			else:
				texts.append("It will burn about %d more hours." % ceili(left / 60.0))
			if has_smoke(obj):
				texts.append("Thick white smoke rises high above it.")
		elif obj.type in BUILT_SHELTERS:
			texts.append("It is in %d%% condition." % roundi(obj.durability))
		elif obj.type == "sand_drawing":
			texts.append(_sign_text(obj))
		elif obj.type == "raft":
			texts.append(_raft_text(obj))
		elif obj.type == "rain_catcher":
			texts.append("It holds no water right now." if obj.water < 1.0 else "It holds about %d units of rainwater (a bottle takes 50)." % floori(obj.water))
		elif obj.type == "palm":
			texts.append(["No coconuts up there right now.", "One coconut hangs high up.", "%d coconuts hang high up." % obj.coconuts][mini(obj.coconuts, 2)])
	texts.append(d.terrain.get(terrain_at(cell), ""))
	if terrain_at(cell) in ["water", "shallow", "reef", "lagoon"] or cell in _flood_strip:
		texts.append(tide_text())
		texts.append(Weather.wind_text())
	if terrain_at(cell) == "fresh_water":
		texts.append("The pool is nearly dry." if pool_water < POOL_DRINK else ("There is water for a few drinks." if pool_water < 120.0 else "The pool is full of rainwater."))
	if Weather.storm_warning:
		texts.append("Dark clouds pile up in the south-east and the wind rises: a storm is coming.")
	if is_mountain(cell) and terrain_at(cell) != "cliff":
		texts.append(d.mountain)
	elif height(cell) == 1:
		texts.append(d.slope)
	for kind: String in RESOURCES:
		if resource_max(cell, kind) > 0:
			texts.append(d.food[kind][0 if resource_left(cell, kind) > 0 else 1])
	for kind in animals.seen_on(cell):
		texts.append(d.animals.get(kind, ""))
	var pile := pile_at(cell)
	if pile:
		var names: Array[String] = []
		for s in pile.storage.stacks:
			names.append("%s%s" % [Data.stack_name(s), " ×%d" % int(s.count) if s.count > 1 else ""])
		texts.append("On the ground: " + ", ".join(names) + ".")
	return " ".join(texts.filter(func(t: String) -> bool: return not t.is_empty()))


## What a hex shows for the codex: its object, terrain and the shore food living there.
func codex_keys(cell: Vector2i) -> Array[String]:
	var keys: Array[String] = ["terrain:" + terrain_at(cell)]
	var obj := object_at(cell)
	if obj:
		keys.append("object:" + obj.type)
	for kind: String in RESOURCES:
		if resource_max(cell, kind) > 0:
			keys.append("resource:" + kind)
	# The animals seen there: the dangerous ones have their codex entries.
	var seen := animals.seen_on(cell)
	if "snake" in seen:
		keys.append("danger:sea_snake")
	if "fin" in seen:
		keys.append("danger:shark")
	return keys


## How far above the hex centre the thing on it reaches, in art pixels.
func object_height(cell: Vector2i) -> float:
	var obj := object_at(cell)
	return OBJECTS[obj.type].anchor.y if obj else 8.0


## The see-through building being placed: green where it can be built, red where not.
## Remembers how far work got when it stopped before its end.
func save_work(task: Dictionary, minutes: float) -> void:
	var key := ActionRules.work_key(task)
	if not key.is_empty() and minutes > 0.0:
		work_done[key] = {minutes = minutes, at = GameClock.minutes}


## How far this work got before (0 if never, or too long ago); forgotten once picked up.
func take_work(task: Dictionary) -> float:
	var key := ActionRules.work_key(task)
	if key.is_empty() or not work_done.has(key):
		return 0.0
	var entry: Dictionary = work_done[key]
	work_done.erase(key)
	if GameClock.minutes - float(entry.at) > WORK_KEPT_MINUTES:
		return 0.0
	return float(entry.minutes)


func show_blueprint(type: String, cell: Vector2i, ok: bool) -> void:
	if _blueprint == null:
		_blueprint = Sprite2D.new()
		_blueprint.centered = false
		_blueprint.z_index = 10
		add_child(_blueprint)
	var def: Dictionary = OBJECTS[type]
	_blueprint.texture = def.texture
	_blueprint.offset = -def.anchor
	_blueprint.position = cell_to_position(cell)
	_blueprint.modulate = Color(0.45, 1.0, 0.45, 0.7) if ok else Color(1.0, 0.4, 0.35, 0.7)
	_blueprint.show()
	show_marker(cell)


func hide_blueprint() -> void:
	if _blueprint:
		_blueprint.hide()
	hide_marker()


func show_marker(cell: Vector2i) -> void:
	_marker.position = cell_to_position(cell)
	_marker.show()


func hide_marker() -> void:
	_marker.hide()


## The hex a quest step is about: a pulsing golden ring (docs/design/tutorial.md).
const QUEST_MARKER := preload("res://art/placeholder/quest_marker.png")
var _quest_marker: Sprite2D
var _quest_pulse: Tween


func show_quest_marker(cell: Vector2i) -> void:
	if _quest_marker == null:
		_quest_marker = Sprite2D.new()
		_quest_marker.texture = QUEST_MARKER
		_quest_marker.centered = _marker.centered
		_quest_marker.offset = _marker.offset
		_quest_marker.z_index = _marker.z_index
		_quest_marker.z_as_relative = _marker.z_as_relative
		_marker.add_sibling(_quest_marker)
		_quest_pulse = create_tween().set_loops()
		_quest_pulse.tween_property(_quest_marker, "modulate", Color(1, 1, 1, 1.0), 0.6)
		_quest_pulse.tween_property(_quest_marker, "modulate", Color(1, 1, 1, 0.35), 0.6)
	_quest_marker.position = cell_to_position(cell)
	_quest_marker.show()


func hide_quest_marker() -> void:
	if _quest_marker:
		_quest_marker.hide()


## The nearest seen hex (by steps) to `from` matching the filter, or (-9999, -9999).
func nearest_cell(from: Vector2i, filter: Callable) -> Vector2i:
	var best := Vector2i(-9999, -9999)
	var best_d := 1 << 30
	for cell: Vector2i in _terrain:
		if not is_seen(cell) or not filter.call(cell):
			continue
		var d := hex_distance(from, cell)
		if d < best_d:
			best_d = d
			best = cell
	return best


## The marked hex's main action, as a thought bubble over the hex (docs/design/ui.md, step 4).
func show_main_icon(cell: Vector2i, icon: String) -> void:
	if _main_icon == null:
		_main_icon = ActionBubble.new()
		_main_icon.show_bar = false
		_main_icon.z_index = 10
		add_child(_main_icon)
	_main_icon.icon = load("res://art/placeholder/icons/%s.png" % icon)
	_main_icon.position = cell_to_position(cell) - Vector2(0, object_height(cell))
	_main_icon.show()


func hide_main_icon() -> void:
	if _main_icon:
		_main_icon.hide()


# --- Moving around ---------------------------------------------------------

## Walking to a free hex: {path} or {} if impossible.
func plan_walk(character: Character, cell: Vector2i) -> Dictionary:
	var start := character.next_cell()
	if not is_passable(cell) or cell == start:
		return {}
	var path := find_path(start, cell)
	return {path = path} if not path.is_empty() else {}


## Walking towards any hex: onto it if possible, otherwise to the reachable hex nearest to it
## (the cheapest walk among the nearest). An empty path when already as close as it gets, {}
## when it can't be reached.
func plan_walk_near(character: Character, cell: Vector2i) -> Dictionary:
	var plan := plan_walk(character, cell)
	if not plan.is_empty() or cell == character.next_cell():
		return plan
	var start := character.next_cell()
	var seen := {cell: true}
	var ring: Array[Vector2i] = [cell]
	for _step in 8:
		var next: Array[Vector2i] = []
		var best: Array[Vector2i] = []
		var best_cost := INF
		var here := false
		for c in ring:
			for n in neighbors(c):
				if seen.has(n):
					continue
				seen[n] = true
				next.append(n)
				if n == start:
					here = true
					continue
				if not is_passable(n):
					continue
				var path := find_path(start, n)
				if not path.is_empty() and path_cost(path) < best_cost:
					best = path
					best_cost = path_cost(path)
		# Already as close as it gets: nowhere to go.
		if here:
			return {path = []}
		if not best.is_empty():
			return {path = best}
		ring = next
	return {}


## Doing an action on a hex: {path, action} or {} if it can't be reached.
## Most actions are done from the hex itself or a neighbour; some need standing on it.
func plan_action(character: Character, cell: Vector2i, id: String) -> Dictionary:
	var start := character.next_cell()
	var action := rules.make_task(id, cell)
	if Data.action(id).get("target") == "self":
		action.target = start
		return {path = [], action = action}
	if Data.action(id).get("from_afar", false):
		return {path = [], action = action}
	# Only work on a construction or on a hex that can't be walked onto is done from next to it;
	# everything else standing on the hex itself (docs/design/ui.md).
	var from_next := is_construction(cell) or not is_passable(cell)
	if Data.action(id).get("stand_on", false) or Data.action(id).has("builds") or not from_next:
		if start == cell:
			return {path = [], action = action}
		var path := find_path(start, cell)
		return {path = path, action = action} if not path.is_empty() else {}
	if is_near(start, cell):
		return {path = [], action = action}
	# The cheapest hex next to the target to work from; on a tie, dry land rather than water.
	var best: Array[Vector2i] = []
	var best_cost := INF
	for side in neighbors(cell):
		if not is_passable(side):
			continue
		var path := find_path(start, side)
		if path.is_empty() and side != start:
			continue
		var cost := path_cost(path) + (0.5 if terrain_at(side) == "shallow" else 0.0)
		if cost < best_cost:
			best = path
			best_cost = cost
	return {path = best, action = action} if best_cost < INF else {}


## The next step of a walk into the fog (docs/design/ui.md, step 5), chosen with what is in sight
## now: {cell}, or {stop = "arrived"} or {stop = "blocked"}. `start` is where the walk began,
## `walked` the hexes walked on it.
func fog_step(from: Vector2i, goal: Vector2i, start: Vector2i, walked: Dictionary) -> Dictionary:
	if from == goal:
		return {stop = "arrived"}
	var here := hex_distance(from, goal)
	# Next to a goal that can't be walked onto: as close as it gets.
	if here == 1 and is_seen(goal) and not is_passable(goal):
		return {stop = "arrived"}
	# Only the 3 hexes towards the goal: straight on first, then forward-left and forward-right,
	# the closer first, on a tie the one nearer the line from the start to the goal.
	var straight: Vector2i = HexAStar.line(from, goal, FOG_LINE_NUDGE)[1]
	var ahead := neighbors(straight)
	var sides: Array[Vector2i] = neighbors(from).filter(func(c: Vector2i) -> bool: return c in ahead)
	sides.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if hex_distance(a, goal) != hex_distance(b, goal):
			return hex_distance(a, goal) < hex_distance(b, goal)
		return _off_line(a, start, goal) < _off_line(b, start, goal))
	var choices: Array[Vector2i] = [straight]
	choices.append_array(sides)
	for cell in choices:
		# Free, not walked on this trip, not farther from the goal, not past it.
		if not is_passable(cell) or not can_step(from, cell) or walked.has(cell) \
				or hex_distance(cell, goal) > here or _past_goal(cell, start, goal):
			continue
		return {cell = cell}
	return {stop = "blocked"}


## How far a hex is from the straight line between two others (in map pixels).
func _off_line(cell: Vector2i, a: Vector2i, b: Vector2i) -> float:
	var dir := (cell_to_position(b) - cell_to_position(a)).normalized()
	var offset := cell_to_position(cell) - cell_to_position(a)
	return absf(dir.cross(offset))


## Whether a hex is beyond the goal, seen from the start (a hex level with it, within half a hex,
## isn't).
func _past_goal(cell: Vector2i, start: Vector2i, goal: Vector2i) -> bool:
	var a := cell_to_position(start)
	var line := cell_to_position(goal) - a
	if line.is_zero_approx():
		return false
	var half_hex := (cell_to_position(Vector2i(0, 1)) - cell_to_position(Vector2i.ZERO)).length() / 2.0
	return (cell_to_position(cell) - a).dot(line.normalized()) > line.length() + half_hex + 0.01


## Hexes to step through from start to goal (start excluded); empty if unreachable.
func find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	if is_covered_reef(start):
		return _swim_path(start, goal)
	var result: Array[Vector2i] = []
	if not _astar.has_point(_id(start)) or not _astar.has_point(_id(goal)):
		return result
	for point in _astar.get_point_path(_id(start), _id(goal)):
		result.append(position_to_cell(point))
	if not result.is_empty():
		result.remove_at(0)
	return result


## The way to the nearest land for a character in the water over the covered reef: {path} or
## {} if there's none.
func plan_swim_out(character: Character) -> Dictionary:
	var path := _swim_path(character.next_cell(), NOWHERE)
	return {path = path} if not path.is_empty() else {}


## Out of the water over the covered reef: swimming over seen covered reef to a seen hex out
## of it, then on to the goal (NOWHERE: just out, land before the shallows). Empty if there's no
## way.
func _swim_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var best_cost := INF
	var came := {start: start}
	var ring: Array[Vector2i] = [start]
	var swum := 0
	while not ring.is_empty() and swum * SWIM_COST < best_cost:
		swum += 1
		var next: Array[Vector2i] = []
		for c in ring:
			for n in neighbors(c):
				if came.has(n) or not _seen.has(n) or not can_step(c, n):
					continue
				if is_covered_reef(n):
					came[n] = c
					next.append(n)
					continue
				if not is_passable(n):
					continue
				var rest: Array[Vector2i] = []
				if goal != NOWHERE and n != goal:
					rest = find_path(n, goal)
					if rest.is_empty():
						continue
				var path: Array[Vector2i] = []
				var back := c
				while back != start:
					path.push_front(back)
					back = came[back]
				path.append(n)
				path.append_array(rest)
				var cost := path_cost(path) + (SWIM_COST if goal == NOWHERE and _is_sea(n) else 0.0)
				if cost < best_cost:
					best = path
					best_cost = cost
		ring = next
	return best


# --- Objects and piles -----------------------------------------------------

func add_object(type: String, cell: Vector2i) -> MapObject:
	var obj := _spawn(type, cell)
	_update_path_point(cell)
	_show_known()
	if type in CONSTRUCTIONS:
		_clear_ground(cell)
	return obj


## A construction's hex keeps nothing on the ground: a pile there goes into its storage, or
## onto the land next to it.
func _clear_ground(cell: Vector2i) -> void:
	var pile := pile_at(cell)
	if pile == null:
		return
	var stacks: Array = pile.storage.stacks.duplicate()
	pile.storage.stacks.clear()
	pile.storage.changed.emit()
	drop_all(cell, stacks)


## Removes the object on a hex (a chopped tree) and opens the hex for walking.
func remove_object(cell: Vector2i) -> void:
	var obj := object_at(cell)
	if obj == null:
		return
	obj.queue_free()
	_objects.erase(cell)
	_update_path_point(cell)
	_visible = {}
	update_sight.call_deferred()


## Puts items down on a hex: into the storage standing there (the lean-to, the crate...) if
## there is one and they fit, otherwise on the ground, where they join the pile.
func drop(cell: Vector2i, item: Dictionary) -> void:
	if item.is_empty() or item.count <= 0:
		return
	cell = dry_cell_near(cell)
	var obj := object_at(cell)
	if obj and obj.storage:
		item = obj.storage.add(item)
		if item.count <= 0:
			return
	if is_construction(cell):
		cell = ground_cell_near(cell)
		obj = object_at(cell)
		if obj and obj.storage:
			item = obj.storage.add(item)
			if item.count <= 0:
				return
	var pile := pile_at(cell)
	if pile == null:
		pile = _spawn("pile", cell)
	pile.storage.add(item)


func drop_all(cell: Vector2i, items: Array) -> void:
	for item: Dictionary in items:
		drop(cell, item)


## Where something put down in the shallows ends up: the nearest dry hex beside it.
func dry_cell_near(cell: Vector2i) -> Vector2i:
	if terrain_at(cell) != "shallow":
		return cell
	var fallback := cell
	for n in neighbors(cell):
		if not is_passable(n) or terrain_at(n) == "shallow":
			continue
		var obj := object_at(n)
		if obj == null or obj.storage == null:
			return n
		fallback = n
	return fallback


## Where something put down on a construction's hex ends up: the nearest land around it
## that is dry, walkable and has no construction (a hex with a storage object only if nothing
## better is near).
func ground_cell_near(cell: Vector2i) -> Vector2i:
	var seen := {cell: true}
	var ring: Array[Vector2i] = [cell]
	var fallback := Vector2i(-9999, -9999)
	for _step in 4:
		var next: Array[Vector2i] = []
		for c in ring:
			for n in neighbors(c):
				if seen.has(n):
					continue
				seen[n] = true
				next.append(n)
				if not is_passable(n) or terrain_at(n) == "shallow" or is_construction(n):
					continue
				var obj := object_at(n)
				if obj == null or obj.storage == null:
					return n
				if fallback.x == -9999:
					fallback = n
		ring = next
	return fallback if fallback.x != -9999 else cell


## What is kept on a hex for the inventory window: an object's storage, else the pile.
func storage_at(cell: Vector2i) -> Storage:
	var obj := object_at(cell)
	if obj and obj.storage:
		return obj.storage
	var pile := pile_at(cell)
	return pile.storage if pile else null


func light_fire(obj: MapObject, minutes: float) -> void:
	obj.fuel = minf(max_fuel(obj), obj.fuel + minutes)
	obj.data.burned = true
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
		target += SUN_HEAT * sin(PI * (hour - 8.0) / 10.0) * (0.4 if shade else 1.0)
	# Standing in the water cools the body.
	if terrain_at(character.cell) in ["shallow", "reef"]:
		target -= WATER_COOLS
	# Wrapped in a blanket (a dry one warms more).
	if task.get("id", "") == "wrap_blanket":
		var blanket: Dictionary = task.get("stack", {})
		target += BLANKET_WARMS if blanket.is_empty() or Data.wetness(blanket) == 0 else BLANKET_WARMS / 3.0
	if not GameClock.is_daylight():
		target -= 12.0
		# Off the ground, behind walls.
		if shelter and shelter.type == "hut":
			target += HUT_NIGHT_WARMTH
	if Weather.raining and shelter == null:
		target -= 12.0
	if character.wears_wet_clothes() and (Weather.raining or not GameClock.is_daylight()):
		target -= 12.0
	if lit_fire_near(character.cell):
		target += 25.0
	if not task.is_empty() and (task.kind == "walk" or task.has("costs")):
		target += HARD_WORK_HEAT if task.get("hard", false) else WORK_HEAT
	return {
		target_temperature = target,
		resting = task.get("resting", false),
		sleeping = task.get("sleeping", false),
		rest_bonus = _rest_bonus(shelter, shade),
		hard = task.get("hard", false),
		walking = task.get("kind", "") == "walk",
	}


func _rest_bonus(shelter: MapObject, shade: bool) -> float:
	if shelter:
		var bonus: float = BEDDING[shelter.bedding].rest_bonus if not shelter.bedding.is_empty() else SHELTER_REST_BONUS
		return bonus * (HUT_REST if shelter.type == "hut" else 1.0)
	return SHADE_REST_BONUS if shade else 1.0


func _on_ticked(minutes: float) -> void:
	_update_daylight()
	_update_tide()
	_move_shark(minutes)
	_fill_pool(minutes)
	_daily_washups()
	_burn_fires(minutes)
	_wear_shelters(minutes)
	_weather_on_piles(minutes)
	_weather_in_shelters(minutes)
	_grow_coconuts(minutes)
	_catch_rain(minutes)
	_spoil_kept(minutes)
	_weather_on_signs()
	plane.tick(self)
	if player:
		_weather_on_character(player, minutes)
	_check_washups()


func _burn_fires(minutes: float) -> void:
	for obj: MapObject in _objects.values():
		if obj.type != "fireplace" or obj.fuel <= 0.0:
			continue
		var stage: Dictionary = FIRE_STAGES[fire_stage(obj)]
		obj.fuel = maxf(0.0, obj.fuel - minutes * float(stage.burn) * (float(stage.rain) if Weather.raining else 1.0))
		if obj.fuel <= 0.0:
			fire_out(obj)
			message.emit("The fire went out.")
		elif has_smoke(obj) != obj.has_node("Smoke"):
			_update_fire_look(obj)


func _catch_rain(minutes: float) -> void:
	var hours := minutes / 60.0
	var sunny := not Weather.raining and GameClock.is_daylight()
	for obj: MapObject in _objects.values():
		if obj.type != "rain_catcher":
			continue
		if Weather.raining:
			# A hut's roof next to it feeds it too.
			var fed := 2.0 if neighbors(obj_cell(obj)).any(func(n: Vector2i) -> bool: return object_at(n) != null and object_at(n).type == "hut") else 1.0
			obj.water = minf(CATCHER_MAX, obj.water + CATCHER_RAIN * hours * fed)
		elif sunny:
			obj.water = maxf(0.0, obj.water - CATCHER_SUN * hours)


## Food goes off in storage and in the hands too. Materials kept there don't rot.
func _spoil_kept(minutes: float) -> void:
	for obj: MapObject in _objects.values():
		if obj.storage == null:
			continue
		var changed := false
		for s in obj.storage.stacks:
			if Data.is_food(s.id):
				changed = _age(s, minutes) or changed
		if changed:
			obj.storage.prune()
	if player == null:
		return
	for entry: Dictionary in player.inventory.entries():
		var s: Dictionary = entry.stack
		if Data.is_food(s.id) and _age(s, minutes):
			player.inventory.remove_at(entry.row, entry.index)
			player.inventory.normalize()
			message.emit("The %s went bad." % Data.item(s.id).name.to_lower())


## A stack gets older; true once it has spoiled (its count is then 0).
func _age(s: Dictionary, minutes: float) -> bool:
	var days := float(Data.item(s.id).get("decay_days", 0.0))
	if days <= 0.0:
		return false
	s.data._age = float(s.data.get("_age", 0.0)) + minutes
	if float(s.data._age) >= days * GameClock.MINUTES_PER_DAY:
		s.count = 0
		return true
	return false


## Things lying here are looked after: by a fire, in a shelter, or next to the character.
func _protected(cell: Vector2i) -> bool:
	return lit_fire_near(cell) != null or shelter_at(cell) != null \
		or (player != null and hex_distance(player.cell, cell) <= 1)


## Palms ripen coconuts; now and then one falls to the ground.
func _grow_coconuts(minutes: float) -> void:
	var palms: Array[MapObject] = []
	for obj: MapObject in _objects.values():
		if obj.type != "palm":
			continue
		palms.append(obj)
		if obj.coconuts >= PALM_MAX:
			obj.growth = 0.0
			continue
		obj.growth += minutes
		if obj.growth >= PALM_GROW_DAYS * GameClock.MINUTES_PER_DAY:
			obj.growth = 0.0
			obj.coconuts += 1
	if _next_fall < 0.0:
		_next_fall = GameClock.minutes + _fall_delay()
	if GameClock.minutes < _next_fall:
		return
	_next_fall = GameClock.minutes + _fall_delay()
	var ripe := palms.filter(func(p: MapObject) -> bool: return p.coconuts > 0)
	if ripe.is_empty():
		return
	var palm: MapObject = ripe[_rng.randi() % ripe.size()]
	palm.coconuts -= 1
	var cell := obj_cell(palm)
	drop(cell, Data.stack("coconut"))
	if player and hex_distance(player.cell, cell) <= FALL_HEARD:
		message.emit("Thud! A coconut fell from a palm nearby.")


func _fall_delay() -> float:
	return _rng.randf_range(FALL_MIN_DAYS, FALL_MAX_DAYS) * GameClock.MINUTES_PER_DAY


func _wear_shelters(minutes: float) -> void:
	var days := minutes / GameClock.MINUTES_PER_DAY
	for obj: MapObject in _objects.values():
		if obj.type not in BUILT_SHELTERS:
			continue
		var wear := SHELTER_STORM_WEAR if Weather.storm else (SHELTER_RAIN_WEAR if Weather.raining else 1.0)
		if obj.type == "hut":
			wear = (SHELTER_RAIN_WEAR if Weather.raining else 1.0) * HUT_WEAR
		obj.durability -= SHELTER_WEAR_PER_DAY * days * wear
		if not obj.bedding.is_empty():
			obj.bedding_left -= BEDDING[obj.bedding].wear_per_day * days
			if obj.bedding_left <= 0.0:
				obj.bedding = ""
				message.emit("The bedding in the %s is worn out." % SHELTER_NAMES[obj.type].to_lower())
		if obj.durability <= 0.0:
			var cell := position_to_cell(obj.position)
			var contents := obj.storage.stacks.duplicate()
			remove_object(cell)
			drop_all(cell, contents)
			message.emit("The %s collapsed." % SHELTER_NAMES[obj.type].to_lower())


## Puts up a raised hut, new or from a lean-to (which keeps everything stored in it).
func build_hut(cell: Vector2i, roof: String) -> void:
	var old := object_at(cell)
	var kept: Array = []
	var bedding := ""
	var bedding_left := 0.0
	if old and old.type == "lean_to":
		kept = old.storage.stacks.duplicate()
		old.storage.stacks.clear()
		bedding = old.bedding
		bedding_left = old.bedding_left
		remove_object(cell)
	var obj := add_object("hut", cell)
	obj.roof = roof
	obj.bedding = bedding
	obj.bedding_left = bedding_left
	for s: Dictionary in kept:
		drop(cell, obj.storage.add(s))
	obj.storage.changed.emit()


## Puts up a lean-to; an aluminium roof looks different.
func build_lean_to(cell: Vector2i, roof: String) -> void:
	var obj := add_object("lean_to", cell)
	obj.roof = roof
	if roof == "aluminium_sheet":
		obj.texture = LEAN_TO_METAL


## Rain soaks piles, the sun dries them, materials decay; things in a lean-to dry slowly.
## Piles are few and cheap to update.
func _weather_on_piles(minutes: float) -> void:
	for cell: Vector2i in _piles.keys():
		var storage: Storage = _piles[cell].storage
		var where := _weather_at(cell, false)
		var changed := false
		var exposed := not _protected(cell)
		for s in storage.stacks:
			changed = _wet_or_dry(s, minutes, where) or changed
			if Data.is_food(s.id) or (exposed and Data.wetness(s) > 0):
				changed = _age(s, minutes) or changed
		if changed:
			storage.prune()


func _weather_on_character(character: Character, minutes: float) -> void:
	var where := _weather_at(character.cell, shelter_at(character.cell) != null)
	var changed := false
	for s in character.worn_and_hand_stacks():
		changed = _wet_or_dry(s, minutes, where) or changed
	if changed:
		character.inventory.changed.emit()


## Things kept in a lean-to dry like in the open air, slowly even in rain (faster by a fire
## next to it); the crate and suitcase keep things as they are.
func _weather_in_shelters(minutes: float) -> void:
	for cell: Vector2i in _objects:
		var obj: MapObject = _objects[cell]
		if obj.type not in BUILT_SHELTERS:
			continue
		var where := _weather_at(cell, true)
		var changed := false
		for s in obj.storage.stacks:
			changed = _wet_or_dry(s, minutes, where) or changed
		if changed:
			obj.storage.changed.emit()


## What the weather does on a hex right now: "fire", "rain", "shelter" (rain, but under a
## roof), "sun" or "air" (dry weather without sun: night, or shade under a roof).
func _weather_at(cell: Vector2i, sheltered: bool) -> String:
	if lit_fire_near(cell):
		return "fire"
	if Weather.raining:
		return "shelter" if sheltered else "rain"
	var sunny := GameClock.is_daylight()
	return "sun" if sunny and not sheltered else "air"


## Makes a stack wetter or drier; keeps the progress (and the time left to dry) in data keys
## starting with "_". Returns true if its wetness level changed.
func _wet_or_dry(s: Dictionary, minutes: float, where: String) -> bool:
	if not Data.item(s.id).get("wets", false):
		return false
	var level := Data.wetness(s)
	if where == "rain":
		s.data.erase("_drying")
		s.data.erase("_eta")
		if level >= 2:
			s.data.erase("_wetting")
			return false
		var wetting := float(s.data.get("_wetting", 0.0)) + minutes
		var needed := RAIN_TO_DAMP if level == 0 else RAIN_TO_SOAKED
		if wetting >= needed:
			Data.set_wetness(s, level + 1)
			s.data.erase("_wetting")
			return true
		s.data._wetting = wetting
		return false
	s.data.erase("_wetting")
	if level == 0 or not DRY_PER_LEVEL.has(where):
		s.data.erase("_eta")
		return false
	var step: float = DRY_PER_LEVEL[where]
	var drying := float(s.data.get("_drying", 0.0)) + minutes
	var changed := false
	if drying >= step:
		level -= 1
		Data.set_wetness(s, level)
		drying = 0.0
		changed = true
	if level == 0:
		s.data.erase("_drying")
		s.data.erase("_eta")
	else:
		s.data._drying = drying
		s.data._eta = level * step - drying
	return changed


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
			type = obj.type, cell = [cell.x, cell.y], used = obj.used, data = obj.data,
			storage = obj.storage.stacks if obj.storage else [],
			fuel = obj.fuel, durability = obj.durability, roof = obj.roof,
			bedding = obj.bedding, bedding_left = obj.bedding_left,
			coconuts = obj.coconuts, growth = obj.growth, water = obj.water,
		})
	var resources := []
	for cell: Vector2i in _resources:
		resources.append({cell = [cell.x, cell.y], taken = _resources[cell]})
	var piles := []
	for cell: Vector2i in _piles:
		piles.append({cell = [cell.x, cell.y], items = _piles[cell].storage.stacks})
	return {
		map = _map_signature,
		clock = GameClock.to_save(),
		weather = Weather.to_save(),
		plane = plane.to_save(),
		objects = objects,
		piles = piles,
		washups = _washups,
		resources = resources,
		next_fall = _next_fall,
		work_done = work_done,
		pool_water = pool_water,
		washup_day = _washup_day,
		seen = _seen.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y]),
		known_piles = _piles.keys().filter(func(c: Vector2i) -> bool: return _piles[c].known).map(
			func(c: Vector2i) -> Array: return [c.x, c.y]),
		player = player.to_save(),
	}


## Builds the world from the map file, or, when there is a saved game, its terrain from the
## map file and everything else from the save.
func _load_map(path: String, saved: Dictionary) -> void:
	var text := FileAccess.get_file_as_string(path)
	var data: Dictionary = JSON.parse_string(text)
	# A save belongs to one shape of the island (its terrain and heights); when that changes, a new
	# game starts. Things added on the map later don't count (old saves get the special places
	# in ADDED_LATER).
	_map_signature = str((JSON.stringify(data.get("terrain", [])) + JSON.stringify(data.get("heights", []))).hash())
	if saved.get("map", "") != _map_signature:
		saved = {}
	new_game = saved.is_empty()
	water_risk = float(data.get("water_risk", water_risk))
	_places = data.get("places", {})
	_update_tide.call_deferred()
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
			# The reef starts under the water; the tide shows it when it goes out.
			_ground.set_cell(cell, 0, TERRAIN["reef_covered" if _terrain[cell] == "reef" else _terrain[cell]])
	_find_flood_strip()
	if not saved.is_empty():
		_restore(saved)
		# Special places added after the game was saved appear in it too.
		for obj: Dictionary in data.objects:
			var at := Vector2i(obj.cell[0], obj.cell[1])
			if obj.type in ADDED_LATER and object_at(at) == null:
				_spawn(obj.type, at)
				_update_path_point(at)
		return
	for obj: Dictionary in data.objects:
		var cell := Vector2i(obj.cell[0], obj.cell[1])
		var sprite := _spawn(obj.type, cell)
		if obj.type == "palm":
			sprite.coconuts = PALM_START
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


## Where the island's special places are (map "places"): {name: cell or [cells]}.
func place(name: String) -> Variant:
	var value = _places.get(name)
	if value is Array and not value.is_empty() and value[0] is Array:
		return value.map(func(c: Array) -> Vector2i: return Vector2i(c[0], c[1]))
	if value is Array and value.size() == 2:
		return Vector2i(value[0], value[1])
	return value


func obj_cell(obj: Node2D) -> Vector2i:
	return position_to_cell(obj.position)


func _restore(saved: Dictionary) -> void:
	GameClock.from_save(saved.clock)
	Weather.from_save(saved.weather)
	plane.from_save(saved.get("plane", {}))
	for o: Dictionary in saved.objects:
		var obj := _spawn(o.type, Vector2i(o.cell[0], o.cell[1]))
		obj.fuel = float(o.get("fuel", 0.0))
		obj.durability = float(o.get("durability", 100.0))
		obj.roof = o.get("roof", "")
		obj.bedding = o.get("bedding", "")
		obj.bedding_left = float(o.get("bedding_left", 0.0))
		obj.coconuts = int(o.get("coconuts", 0))
		obj.growth = float(o.get("growth", 0.0))
		obj.water = float(o.get("water", 0.0))
		obj.used = bool(o.get("used", false))
		obj.data = o.get("data", {})
		for s: Dictionary in o.get("storage", []):
			drop(obj_cell(obj), obj.storage.add(s))
		if obj.type == "fireplace":
			_update_fire_look(obj)
		if obj.type == "sand_drawing":
			update_sign_look(obj)
		if obj.type == "raft":
			update_raft_look(obj)
		if obj.roof == "aluminium_sheet":
			obj.texture = LEAN_TO_METAL
	for p: Dictionary in saved.piles:
		var cell := Vector2i(p.cell[0], p.cell[1])
		for s: Dictionary in p.items:
			drop(cell, s)
	_washups = saved.get("washups", [])
	for r: Dictionary in saved.get("resources", []):
		_resources[Vector2i(r.cell[0], r.cell[1])] = r.taken
	_next_fall = float(saved.get("next_fall", -1.0))
	work_done = saved.get("work_done", {})
	pool_water = float(saved.get("pool_water", POOL_START))
	_washup_day = int(saved.get("washup_day", 1))
	for c: Array in saved.get("seen", []):
		_seen[Vector2i(c[0], c[1])] = true
		_open_path_point(Vector2i(c[0], c[1]))
		_fog_cell(Vector2i(c[0], c[1]))
	for c: Array in saved.get("known_piles", []):
		var pile := pile_at(Vector2i(c[0], c[1]))
		if pile:
			pile.known = true
	# Older saves could have piles on a construction's hex: they move next to it.
	for cell: Vector2i in _piles.keys():
		if is_construction(cell):
			_clear_ground(cell)
	# Older saves could have a pile hidden under a storage object: move it inside.
	for cell: Vector2i in _piles.keys():
		var obj := object_at(cell)
		if obj and obj.storage:
			var stacks: Array = _piles[cell].storage.stacks.duplicate()
			_piles[cell].storage.stacks.clear()
			for s: Dictionary in stacks:
				var left := obj.storage.add(s)
				if left.count > 0:
					_piles[cell].storage.stacks.append(left)
			_piles[cell].storage.prune()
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
		sprite.offset = -def.anchor
		sprite.modulate = def.get("tint", Color.WHITE)
		if def.has("storage"):
			sprite.storage = Storage.new(def.storage)
			sprite.storage.changed.connect(storage_changed.emit)
	_things.add_child(sprite)
	if type in TALL:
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
	var big := {}
	var small := false
	for s in pile.storage.stacks:
		if Storage.size_class(s.id) == "big":
			big[s.id] = big.get(s.id, 0) + int(s.count)
		else:
			small = true
	var look: Array = PILE_LOOKS.heap
	if big.size() > 1:
		look = PILE_LOOKS.big_heap
	elif big.size() == 1:
		var id: String = big.keys()[0]
		var several: bool = big[id] > 1
		if BIG_LOOKS.has(id):
			look = BIG_LOOKS[id][1 if several else 0]
		else:
			look = PILE_LOOKS.big_heap
	pile.set_look(look[0], 1, look[1])
	# Smaller things next to big ones: a small heap beside them.
	var side := pile.get_node_or_null("SideHeap") as Sprite2D
	if not big.is_empty() and small:
		if side == null:
			side = Sprite2D.new()
			side.name = "SideHeap"
			side.texture = PILE_LOOKS.heap[0]
			side.centered = false
			side.offset = -PILE_LOOKS.heap[1] + SIDE_HEAP_OFFSET
			pile.add_child(side)
	elif side:
		side.queue_free()


## Shows a fire as it is now (its stage, lit or out, smoke).
func update_fire(obj: MapObject) -> void:
	_update_fire_look(obj)


func _update_fire_look(obj: MapObject) -> void:
	var look: Array = FIRE_STAGES[fire_stage(obj)]["lit" if obj.fuel > 0.0 else "out"]
	obj.set_look(look[0], look[1], look[2])
	# Thick smoke above it while green leaves smoulder.
	var smoke: MapObject = obj.get_node_or_null("Smoke")
	if has_smoke(obj) and smoke == null:
		smoke = MapObject.new()
		smoke.name = "Smoke"
		smoke.set_look(SMOKE_TEXTURE, 2, Vector2(7, 22) + Vector2(0, look[2].y - 4))
		smoke.centered = obj.centered
		obj.add_child(smoke)
	elif not has_smoke(obj) and smoke != null:
		smoke.queue_free()
		obj.remove_child(smoke)


# --- The fire's stages (docs/design/endings.md) ----------------------------------

# --- Signs in the sand and the search plane (docs/design/endings.md) -------------------

## The search plane: its passes and whether anyone saw a signal.
var plane := SearchPlane.new()


## A drawing in the sand, faint: only lines drawn with a stick.
func add_drawing(cell: Vector2i, shape: String) -> MapObject:
	var obj := add_object("sand_drawing", cell)
	obj.data = {shape = shape, stones = 0, logs = 0}
	update_sign_look(obj)
	return obj


## How much of the sign is laid in stones (a log counts as LOG_AS_STONES).
func sign_fill(obj: MapObject) -> int:
	return int(obj.data.get("stones", 0)) + int(obj.data.get("logs", 0)) * LOG_AS_STONES


func is_sign_bold(obj: MapObject) -> bool:
	return sign_fill(obj) >= SIGN_FULL


## Faint lines, or stones: fainter while the sign is half done.
func update_sign_look(obj: MapObject) -> void:
	var fill := sign_fill(obj)
	obj.set_look(SIGN_LOOKS[obj.data.shape][1 if fill > 0 else 0], 1, OBJECTS.sand_drawing.anchor)
	obj.self_modulate.a = 1.0 if fill == 0 else 0.45 + 0.55 * minf(1.0, float(fill) / SIGN_FULL)


func sign_name(obj: MapObject) -> String:
	var shape: String = SIGN_SHAPES[obj.data.shape]
	var fill := sign_fill(obj)
	if fill == 0:
		return "%s in the sand" % shape
	if fill >= SIGN_FULL:
		return "%s in stones" % shape
	return "%s in stones  ·  %d%%" % [shape, roundi(100.0 * fill / SIGN_FULL)]


func _sign_text(obj: MapObject) -> String:
	var fill := sign_fill(obj)
	if fill == 0:
		return "Lines drawn in the sand with a stick. The tide or the rain will wash them away."
	if fill >= SIGN_FULL:
		return "Laid out big and bold in stones and logs, made to last. It could be taken apart again."
	return "Partly laid out in stones and logs: about %d%% done." % roundi(100.0 * fill / SIGN_FULL)


## A faint drawing goes with the rain; a storm scatters part of a sign of stones (once a storm).
func _weather_on_signs() -> void:
	for obj: MapObject in _objects.values().duplicate():
		if obj.type != "sand_drawing":
			continue
		var cell := obj_cell(obj)
		if sign_fill(obj) == 0 and Weather.raining:
			remove_object(cell)
			if in_sight(cell):
				message.emit("The rain washed the drawing in the sand away.")
		elif Weather.storm and int(obj.data.get("storm", 0)) != Weather.storm_count:
			obj.data.storm = Weather.storm_count
			_scatter_sign(obj, "The storm scattered part of the sign.")


## The sea over the beach: a faint drawing is gone, a sign of stones partly scattered.
func _flood_sign(cell: Vector2i) -> void:
	var obj := object_at(cell)
	if obj == null or obj.type != "sand_drawing":
		return
	if sign_fill(obj) == 0:
		remove_object(cell)
		if in_sight(cell):
			message.emit("The tide washed the drawing in the sand away.")
	else:
		_scatter_sign(obj, "The tide scattered part of the sign.")


func _scatter_sign(obj: MapObject, text: String) -> void:
	var stones := int(obj.data.get("stones", 0))
	var logs := int(obj.data.get("logs", 0))
	obj.data.stones = stones - ceili(stones * SIGN_SCATTER)
	obj.data.logs = logs - int(logs * SIGN_SCATTER + _rng.randf())
	update_sign_look(obj)
	if in_sight(obj_cell(obj)):
		message.emit(text)


# --- The raft (docs/design/endings.md#ending-2-the-raft-escape-guided) -----------------

func add_raft(cell: Vector2i) -> MapObject:
	var obj := add_object("raft", cell)
	obj.data = {logs = 0, ropes = 0, sail = false, oar = false}
	update_raft_look(obj)
	return obj


## The raft on the island (one at a time), or null.
func find_raft() -> MapObject:
	for obj: MapObject in _objects.values():
		if obj.type == "raft":
			return obj
	return null


## "deck", "sail", "oar", "roof" or "supplies" (enough water and food for a good voyage).
func raft_part(obj: MapObject, part: String) -> bool:
	match part:
		"deck":
			return int(obj.data.get("logs", 0)) >= RAFT_LOGS and int(obj.data.get("ropes", 0)) >= RAFT_ROPES
		"sail", "oar":
			return bool(obj.data.get(part, false))
		"roof":
			return not obj.roof.is_empty()
		"supplies":
			var days := raft_supplies(obj)
			return days.water >= RAFT_WATER_DAYS and days.food >= RAFT_FOOD_DAYS
	return false


func raft_has(part: String) -> bool:
	var raft := find_raft()
	return raft != null and raft_part(raft, part)


func _deck_share(obj: MapObject) -> float:
	return (minf(1.0, float(obj.data.get("logs", 0)) / RAFT_LOGS) + minf(1.0, float(obj.data.get("ropes", 0)) / RAFT_ROPES)) / 2.0


## Days of water and of food loaded (rations at sea): {water, food}.
func raft_supplies(obj: MapObject) -> Dictionary:
	var water := 0.0
	var food := 0.0
	var spear := false
	for s: Dictionary in obj.storage.stacks:
		var def := Data.item(s.id)
		var n := float(s.count)
		if ActionRules.has_water(s) and s.data.water != "sea":
			water += float(def.capacity) * n
		water += float(def.get("drink", {}).get("water", 0.0)) * n + float(def.get("open_water", 0.0)) * n
		# Food that keeps for the voyage (not raw or cooked fish, which spoil in a day or two).
		if def.has("eat") and float(def.get("decay_days", 99)) >= 3.0:
			food += float(def.eat.food) * n
		for opened: String in def.get("opens_to", {}):
			food += float(Data.item(opened).get("eat", {}).get("food", 0.0)) * n
		spear = spear or s.id in ["spear", "gig"]
	var days := {water = water / RAFT_WATER_PER_DAY, food = food / RAFT_FOOD_PER_DAY}
	if obj.roof == "aluminium_sheet":
		days.water += RAFT_METAL_ROOF_DAYS
	if spear:
		days.food += RAFT_SPEAR_DAYS
	return days


## "Water: 4 of 10 days  ·  Food: 6 of 7 days" ("" with no raft).
func raft_supplies_text() -> String:
	var raft := find_raft()
	if raft == null:
		return ""
	var days := raft_supplies(raft)
	return "Water: %d of %d days  ·  Food: %d of %d days" % [floori(days.water), RAFT_WATER_DAYS, floori(days.food), RAFT_FOOD_DAYS]


func _raft_text(obj: MapObject) -> String:
	var texts: Array[String] = []
	if not raft_part(obj, "deck"):
		texts.append("The deck has %d of %d logs and %d of %d ropes." % [mini(int(obj.data.logs), RAFT_LOGS), RAFT_LOGS, mini(int(obj.data.ropes), RAFT_ROPES), RAFT_ROPES])
	else:
		texts.append("The deck is lashed tight.")
		var missing: Array[String] = []
		for part: String in ["sail", "oar", "roof"]:
			if not raft_part(obj, part):
				missing.append({sail = "a mast and a sail", oar = "a steering oar", roof = "a roof"}[part])
		if not missing.is_empty():
			texts.append("Still to come: %s." % ", ".join(missing))
	texts.append(raft_supplies_text() + ".")
	return " ".join(texts)


## The deck, fainter while it is a site; the mast and sail, the oar and the roof on it.
func update_raft_look(obj: MapObject) -> void:
	obj.self_modulate.a = 0.35 + 0.65 * _deck_share(obj)
	var parts := {Sail = "sail" if obj.data.get("sail", false) else "", Oar = "oar" if obj.data.get("oar", false) else "", Roof = obj.roof}
	var offsets := {Sail = Vector2(5, 24), Oar = Vector2(19, 1), Roof = Vector2(10, 9)}
	for node_name: String in parts:
		var child: MapObject = obj.get_node_or_null(node_name)
		if parts[node_name] == "":
			if child:
				obj.remove_child(child)
				child.queue_free()
			continue
		if child == null:
			child = MapObject.new()
			child.name = node_name
			child.centered = false
			obj.add_child(child)
		child.set_look(RAFT_PARTS[parts[node_name]], 1, offsets[node_name] + OBJECTS.raft.anchor - Vector2(13, 9))


## What could be seen from the air now: [{kind, cell}]; kinds as in SearchPlane.CHANCES.
func signals() -> Array:
	var result := []
	for obj: MapObject in _objects.values():
		var cell := obj_cell(obj)
		if obj.type == "fireplace" and obj.fuel > 0.0:
			if fire_stage(obj) == "bonfire":
				result.append({kind = "bonfire_smoke" if has_smoke(obj) else "bonfire", cell = cell})
			elif has_smoke(obj):
				result.append({kind = "smoke", cell = cell})
		elif obj.type == "sand_drawing" and is_sign_bold(obj):
			result.append({kind = "sign_words" if obj.data.shape in ["sos", "help"] else "sign_shape", cell = cell})
	return result


## Trees on or next to the hex (a fire there is half as easy to see from the air).
func trees_near(cell: Vector2i) -> bool:
	for c: Vector2i in [cell] + neighbors(cell):
		var obj := object_at(c)
		if obj and obj.type in ["tree", "palm", "pandanus"]:
			return true
	return false


## Next to the open sea (the plane is seen there, not only heard).
func by_the_sea(cell: Vector2i) -> bool:
	return ([cell] + neighbors(cell)).any(func(c: Vector2i) -> bool: return terrain_at(c) in ["water", "shallow", "lagoon", "reef"])


## Whether something of this type stands anywhere on the island (a lean-to built...).
func has_object_of(type: String) -> bool:
	return _objects.values().any(func(obj: MapObject) -> bool: return obj.type == type)


## "fire", "campfire" or "bonfire". Fireplaces from before the stages are campfires.
func fire_stage(obj: MapObject) -> String:
	return obj.data.get("stage", "campfire")


func set_fire_stage(obj: MapObject, stage: String) -> void:
	obj.data.stage = stage
	obj.fuel = minf(obj.fuel, max_fuel(obj))
	_update_fire_look(obj)


func max_fuel(obj: MapObject) -> float:
	return float(FIRE_STAGES[fire_stage(obj)].max_fuel)


## Game minutes the fire burns on (in dry weather).
func fire_minutes_left(obj: MapObject) -> float:
	return obj.fuel / float(FIRE_STAGES[fire_stage(obj)].burn)


func is_fire_full(obj: MapObject) -> bool:
	return obj.fuel >= max_fuel(obj) * FIRE_FULL


func has_smoke(obj: MapObject) -> bool:
	return obj.fuel > 0.0 and GameClock.minutes < float(obj.data.get("smoke_until", -1.0))


## The fire goes out: a bonfire leaves its campfire ring.
func fire_out(obj: MapObject) -> void:
	obj.fuel = 0.0
	obj.data.out_at = GameClock.minutes
	obj.data.erase("smoke_until")
	if fire_stage(obj) == "bonfire":
		obj.data.stage = "campfire"
	_update_fire_look(obj)


## What a fire is called now, with the time it has left.
func fire_name(obj: MapObject, live := true) -> String:
	var stage: Dictionary = FIRE_STAGES[fire_stage(obj)]
	if obj.fuel <= 0.0:
		return stage.out_name
	if not live:
		return stage.name
	var left := fire_minutes_left(obj)
	return "%s  ·  %s left" % [stage.name, ("%d min" % ceili(left)) if left < 60.0 else ("%d h" % ceili(left / 60.0))]


func _build_paths() -> void:
	for cell: Vector2i in _terrain:
		_update_path_point(cell)


## A hex just seen: paths may go over it from now on.
func _open_path_point(cell: Vector2i) -> void:
	if _astar.has_point(_id(cell)):
		_astar.set_point_disabled(_id(cell), false)


## Adds or removes a hex from pathfinding after its object changed.
func _update_path_point(cell: Vector2i) -> void:
	if not _terrain.has(cell):
		return
	var id := _id(cell)
	if is_passable(cell):
		if not _astar.has_point(id):
			# Paths keep out of the water unless there is no other way.
			_astar.add_point(id, cell_to_position(cell), step_cost(cell))
			# Paths go only over hexes the character has seen, never through the fog.
			_astar.set_point_disabled(id, not _seen.has(cell))
		else:
			_astar.set_point_weight_scale(id, step_cost(cell))
		for side in neighbors(cell):
			if _astar.has_point(_id(side)) and can_step(cell, side) \
					and not _astar.are_points_connected(id, _id(side)):
				_astar.connect_points(id, _id(side))
	elif _astar.has_point(id):
		_astar.remove_point(id)
