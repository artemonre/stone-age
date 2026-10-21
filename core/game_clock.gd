extends Node
## The single game clock. No other system reads real-world time.
## The time model only decides what moves this clock forward.

signal ticked(minutes: float)

enum Model { ACTION_TIME, REAL_TIME }

const MINUTES_PER_DAY := 1440.0
## The sun (docs/design/interruptions.md): fixed for now, in hours. Everything that depends on
## day and night asks is_daylight() or these, so the seasons can move them later.
const SUNRISE := 6.0
const SUNSET := 18.5
## Game minutes per real second while someone is acting (action-time model).
const ACTION_RATE := 40.0
## Game minutes per real second in the real-time model.
const REAL_RATE := 20.0
## Real-time speed-up while the main character does a long action.
const FAST_FORWARD := 4.0

var model := Model.ACTION_TIME
var paused := false
## Set while the main character does a long action; only matters in real-time.
var fast_forward := false
var minutes := 8 * 60.0 # day 1, 08:00

var _busy := {}
var _holds := {}


## Back to the start of a new game (the time model chosen stays).
func reset() -> void:
	minutes = 8 * 60.0
	paused = false
	fast_forward = false
	_busy.clear()
	_holds.clear()


func to_save() -> Dictionary:
	return {minutes = minutes, model = model}


func from_save(data: Dictionary) -> void:
	minutes = float(data.minutes)
	model = int(data.get("model", Model.ACTION_TIME)) as Model


func set_busy(who: Object, busy: bool) -> void:
	if busy:
		_busy[who] = true
	else:
		_busy.erase(who)


## Stops the clock in every model until released: events, open menus, the app in the background.
func hold(reason: String) -> void:
	_holds[reason] = true


func release(reason: String) -> void:
	_holds.erase(reason)


func is_held() -> bool:
	return not _holds.is_empty()


func is_fast_forwarding() -> bool:
	return model == Model.REAL_TIME and fast_forward and not paused and not is_held()


func day() -> int:
	return int(minutes / MINUTES_PER_DAY) + 1


func hour() -> float:
	return fmod(minutes, MINUTES_PER_DAY) / 60.0


## The sun is up (sunrise to sunset); night otherwise.
func is_daylight() -> bool:
	var h := hour()
	return h >= SUNRISE and h < SUNSET


## Game minutes from now until the next sunrise.
func minutes_to_sunrise() -> float:
	return fposmod(SUNRISE * 60.0 - fmod(minutes, MINUTES_PER_DAY), MINUTES_PER_DAY)


func time_text() -> String:
	var m := int(fmod(minutes, MINUTES_PER_DAY))
	return "Day %d  ·  %02d:%02d" % [day(), m / 60, m % 60]


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			hold("background")
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			release("background")


func _process(delta: float) -> void:
	if is_held():
		return
	var rate := 0.0
	match model:
		Model.ACTION_TIME:
			if not _busy.is_empty():
				rate = ACTION_RATE
		Model.REAL_TIME:
			if not paused:
				rate = REAL_RATE * (FAST_FORWARD if fast_forward else 1.0)
	if rate > 0.0:
		var step := rate * delta
		minutes += step
		ticked.emit(step)
