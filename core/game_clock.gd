extends Node
## The single game clock. No other system reads real-world time.
## The time model only decides what moves this clock forward.

signal ticked(minutes: float)

enum Model { ACTION_TIME, REAL_TIME }

const MINUTES_PER_DAY := 1440.0
## Game minutes per real second while someone is acting (action-time model).
const ACTION_RATE := 40.0
## Game minutes per real second in the real-time model.
const REAL_RATE := 20.0

var model := Model.ACTION_TIME
var paused := false
var minutes := 8 * 60.0 # day 1, 08:00

var _busy := {}


func set_busy(who: Object, busy: bool) -> void:
	if busy:
		_busy[who] = true
	else:
		_busy.erase(who)


func day() -> int:
	return int(minutes / MINUTES_PER_DAY) + 1


func hour() -> float:
	return fmod(minutes, MINUTES_PER_DAY) / 60.0


func time_text() -> String:
	var m := int(fmod(minutes, MINUTES_PER_DAY))
	return "Day %d  ·  %02d:%02d" % [day(), m / 60, m % 60]


func _process(delta: float) -> void:
	var rate := 0.0
	match model:
		Model.ACTION_TIME:
			if not _busy.is_empty():
				rate = ACTION_RATE
		Model.REAL_TIME:
			if not paused:
				rate = REAL_RATE
	if rate > 0.0:
		var step := rate * delta
		minutes += step
		ticked.emit(step)
