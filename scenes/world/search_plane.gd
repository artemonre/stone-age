class_name SearchPlane
extends RefCounted
## The search plane and the bold rescue (docs/design/endings.md#ending-1-the-bold-rescue-hidden).
## On days 1–5 a plane passes once or twice a day, by day only, far away; a pass lasts about
## half an hour. During a pass, each signal on the island gets one roll: a bonfire, smoke, a
## finished sign of stones. A bonfire burning after sunset on a search day gets one roll a
## night. A success shows nothing then: the boat comes the next morning.

## The days the search goes on.
const SEARCH_DAYS := 5
const PASS_MINUTES := 30.0
## Passes start between these hours (the first day: not before FIRST_DAY_FROM).
const PASS_FROM := 7.0
const PASS_TO := 18.0
const FIRST_DAY_FROM := 9.0
## Two passes on one day are at least this far apart.
const MIN_HOURS_APART := 2.0
## The chances per pass (endings.md#the-chances): morning, midday and afternoon (sun glare),
## the last 2 hours before sunset.
const CHANCES := {
	bonfire = [0.50, 0.35, 0.70],
	bonfire_smoke = [0.70, 0.55, 0.85],
	smoke = [0.20, 0.20, 0.20],
	sign_words = [0.25, 0.25, 0.25],
	sign_shape = [0.10, 0.10, 0.10],
}
## A bonfire burning after sunset on a search day: once a night ("someone late on duty").
const NIGHT_CHANCE := 0.25
## A fire under or next to trees: the smoke spreads under the canopy.
const UNDER_TREES := 0.5

## The passes planned: [{start (game minutes), heard}].
var passes: Array = []
## The last day passes were planned for.
var planned_day := 0
## The pass going on now ({} if none), and the signals already rolled in it.
var current := {}
var _rolled := {}
## The last night a bonfire was rolled for.
var night_rolled := 0
## Someone saw a signal: the boat comes the morning after this day (0: nobody has).
var seen_on_day := 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func tick(world: World) -> void:
	var now := GameClock.minutes
	var day := GameClock.day()
	if day <= SEARCH_DAYS and planned_day < day:
		_plan(day)
	for p: Dictionary in passes:
		if not p.heard and now >= p.start:
			p.heard = true
			# A pass long gone (a long sleep) is missed.
			if now < p.start + PASS_MINUTES:
				current = p
				_rolled.clear()
				world.plane_heard.emit()
	if not current.is_empty():
		_roll_signals(world)
		if now >= current.start + PASS_MINUTES:
			current = {}
			world.plane_gone.emit()
	# At night, a bonfire after sunset on a search day.
	if day <= SEARCH_DAYS and GameClock.hour() >= GameClock.SUNSET and night_rolled < day:
		var fires := _bonfires(world)
		if not fires.is_empty():
			night_rolled = day
			var chance := NIGHT_CHANCE * (UNDER_TREES if fires.all(world.trees_near) else 1.0)
			_roll(chance)
	# The morning after: the boat.
	if seen_on_day > 0 and day > seen_on_day and GameClock.is_daylight():
		seen_on_day = -1
		world.rescued.emit()


## A pass right now (the debug tool).
func pass_now() -> void:
	passes.append({start = GameClock.minutes, heard = false})


func _plan(day: int) -> void:
	planned_day = day
	var from := FIRST_DAY_FROM if day == 1 else PASS_FROM
	var day_start := float(day - 1) * GameClock.MINUTES_PER_DAY
	var starts: Array[float] = [_rng.randf_range(from, PASS_TO)]
	if _rng.randf() < 0.5:
		# A second pass, never on top of the first.
		var second := _rng.randf_range(from, PASS_TO)
		if absf(second - starts[0]) >= MIN_HOURS_APART:
			starts.append(second)
	for hour: float in starts:
		passes.append({start = day_start + hour * 60.0, heard = false})


## Each signal on the island gets one roll per pass, at the moment it is first there.
func _roll_signals(world: World) -> void:
	var band := 0 if GameClock.hour() < 12.0 else (2 if GameClock.hour() >= GameClock.SUNSET - 2.0 else 1)
	for s: Dictionary in world.signals():
		var key := "%s:%d,%d" % [s.kind, s.cell.x, s.cell.y]
		if _rolled.has(key):
			continue
		_rolled[key] = true
		var chance: float = CHANCES[s.kind][band]
		if s.kind in ["bonfire", "bonfire_smoke", "smoke"] and world.trees_near(s.cell):
			chance *= UNDER_TREES
		_roll(chance)


func _bonfires(world: World) -> Array:
	return world.signals().filter(func(s: Dictionary) -> bool: return s.kind.begins_with("bonfire")) \
		.map(func(s: Dictionary) -> Vector2i: return s.cell)


func _roll(chance: float) -> void:
	if seen_on_day == 0 and _rng.randf() < chance:
		seen_on_day = GameClock.day()


func to_save() -> Dictionary:
	return {passes = passes, planned_day = planned_day, night_rolled = night_rolled, seen_on_day = seen_on_day}


func from_save(data: Dictionary) -> void:
	passes = data.get("passes", [])
	planned_day = int(data.get("planned_day", 0))
	night_rolled = int(data.get("night_rolled", 0))
	seen_on_day = int(data.get("seen_on_day", 0))
	current = {}
