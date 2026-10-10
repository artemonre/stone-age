extends Node
## The weather: for now only dry or raining. Changes once per game hour, driven by the game clock.

signal changed(raining: bool)

## Chance per game hour that rain starts.
const RAIN_CHANCE := 0.06
const RAIN_HOURS_MIN := 1
const RAIN_HOURS_MAX := 4

var raining := false

var _rng := RandomNumberGenerator.new()
var _minutes := 0.0
var _hours_left := 0


func _ready() -> void:
	_rng.seed = 42
	GameClock.ticked.connect(_on_ticked)


func reset() -> void:
	_minutes = 0.0
	set_raining(false)


func to_save() -> Dictionary:
	return {raining = raining, hours_left = _hours_left, minutes = _minutes}


func from_save(data: Dictionary) -> void:
	_minutes = float(data.get("minutes", 0.0))
	set_raining(bool(data.raining), int(data.get("hours_left", 0)))


## For testing: start or stop the rain right away.
func set_raining(value: bool, hours := 3) -> void:
	raining = value
	_hours_left = hours if value else 0
	changed.emit(raining)


func _on_ticked(minutes: float) -> void:
	_minutes += minutes
	while _minutes >= 60.0:
		_minutes -= 60.0
		_next_hour()


func _next_hour() -> void:
	if raining:
		_hours_left -= 1
		if _hours_left <= 0:
			set_raining(false)
	elif _rng.randf() < RAIN_CHANCE:
		set_raining(true, _rng.randi_range(RAIN_HOURS_MIN, RAIN_HOURS_MAX))
