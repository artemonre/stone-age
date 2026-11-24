extends Node
## The weather (docs/design/dangers.md): rain, the seasons and storms. Changes once per game
## hour, driven by the game clock.
## - Seasons are compressed: the game starts at the end of the dry season; the wet season begins
##   on WET_SEASON_DAY (real seasons last about half a year).
## - Storms come only in the wet season: first warning signs (the sky darkens, the wind rises)
##   for some hours, then hours of wind and heavy rain.

signal changed(raining: bool)
## "warning", "storm" or "over".
signal storm_changed(state: String)
signal season_changed(season: String)
signal wind_changed(offshore: bool)

const WET_SEASON_DAY := 12
## Chance per game hour that rain starts, and how long it lasts, by season.
const RAIN_CHANCE := {dry = 0.025, wet = 0.09}
const RAIN_HOURS := {dry = [1, 2], wet = [1, 5]}
## Chance per game hour in the wet season that a storm starts brewing (about one in five days).
const STORM_CHANCE := 0.008
const STORM_WARNING_HOURS := [3, 4]
const STORM_HOURS := [4, 8]

## The wind (docs/design/endings.md#leaving-wind-and-tide): the trade wind blows from the
## south-east, onto the island. Now and then it turns and blows off the shore for about a day;
## more likely right after a storm.
const OFFSHORE_CHANCE := 0.015
const OFFSHORE_AFTER_STORM := 0.6
const OFFSHORE_HOURS := [12, 30]

var raining := false
## The wind blows off the island, out to sea (the raft can get past the reef).
var offshore := false
var _wind_hours := 0
var storm_warning := false
var storm := false
## Storms so far (each one is asked about once).
var storm_count := 0

var _rng := RandomNumberGenerator.new()
var _minutes := 0.0
var _hours_left := 0
var _storm_hours := 0
var _season := "dry"


func _ready() -> void:
	_rng.seed = 42
	GameClock.ticked.connect(_on_ticked)


func reset() -> void:
	_minutes = 0.0
	storm_warning = false
	storm = false
	storm_count = 0
	_storm_hours = 0
	_season = "dry"
	offshore = false
	_wind_hours = 0
	set_raining(false)


func to_save() -> Dictionary:
	return {raining = raining, hours_left = _hours_left, minutes = _minutes, storm_warning = storm_warning,
		storm = storm, storm_hours = _storm_hours, storm_count = storm_count,
		offshore = offshore, wind_hours = _wind_hours}


func from_save(data: Dictionary) -> void:
	_minutes = float(data.get("minutes", 0.0))
	storm_warning = bool(data.get("storm_warning", false))
	storm = bool(data.get("storm", false))
	_storm_hours = int(data.get("storm_hours", 0))
	storm_count = int(data.get("storm_count", 0))
	offshore = bool(data.get("offshore", false))
	_wind_hours = int(data.get("wind_hours", 0))
	_season = season()
	set_raining(bool(data.raining), int(data.get("hours_left", 0)))


func season() -> String:
	return "wet" if GameClock.day() >= WET_SEASON_DAY else "dry"


## For testing: start or stop the rain right away.
func set_raining(value: bool, hours := 3) -> void:
	raining = value
	_hours_left = hours if value else 0
	changed.emit(raining)


## For testing, and the weather: the wind off the shore (for `hours`) or back onto it.
func set_offshore(value: bool, hours := 24) -> void:
	offshore = value
	_wind_hours = hours if value else 0
	wind_changed.emit(offshore)


## What one feels of the wind, looking at the sea.
func wind_text() -> String:
	if storm:
		return "A gale howls in from the sea."
	if offshore:
		return "The wind has turned: it blows off the island, out to sea."
	return "The trade wind blows in from the south-east, onto the island."


## For testing: a storm brewing right now.
func start_storm_warning() -> void:
	storm_warning = true
	storm_count += 1
	_storm_hours = _rng.randi_range(STORM_WARNING_HOURS[0], STORM_WARNING_HOURS[1])
	storm_changed.emit("warning")


func _on_ticked(minutes: float) -> void:
	_minutes += minutes
	while _minutes >= 60.0:
		_minutes -= 60.0
		_next_hour()


func _next_wind_hour() -> void:
	if storm or storm_warning:
		if offshore:
			set_offshore(false)
	elif offshore:
		_wind_hours -= 1
		if _wind_hours <= 0:
			set_offshore(false)
	elif _rng.randf() < OFFSHORE_CHANCE:
		set_offshore(true, _rng.randi_range(OFFSHORE_HOURS[0], OFFSHORE_HOURS[1]))


func _next_hour() -> void:
	var now := season()
	if now != _season:
		_season = now
		season_changed.emit(now)
	if storm_warning or storm:
		_storm_hours -= 1
		if _storm_hours <= 0:
			if storm_warning:
				storm_warning = false
				storm = true
				_storm_hours = _rng.randi_range(STORM_HOURS[0], STORM_HOURS[1])
				set_raining(true, _storm_hours)
				storm_changed.emit("storm")
			else:
				storm = false
				storm_changed.emit("over")
				# Behind a storm the wind often turns.
				if _rng.randf() < OFFSHORE_AFTER_STORM:
					set_offshore(true, _rng.randi_range(OFFSHORE_HOURS[0], OFFSHORE_HOURS[1]))
	elif now == "wet" and _rng.randf() < STORM_CHANCE:
		start_storm_warning()
	_next_wind_hour()
	if raining:
		_hours_left -= 1
		if _hours_left <= 0 and not storm:
			set_raining(false)
	elif _rng.randf() < RAIN_CHANCE[now]:
		var hours: Array = RAIN_HOURS[now]
		set_raining(true, _rng.randi_range(hours[0], hours[1]))
