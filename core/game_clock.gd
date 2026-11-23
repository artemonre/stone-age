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
## How fast game time runs on screen (docs/design/island.md): an action up to SHORT_ACTION
## minutes long (a step included) runs at BASE_RATE game minutes per real second; longer ones
## faster, up to MAX_RATE, so a 3-hour job takes a few seconds and a night's sleep about eight.
const BASE_RATE := 10.0
const MAX_RATE := 60.0
const SHORT_ACTION := 10.0
## How steeply the speed grows with the length of the action.
const RATE_GROWTH := 0.6

var model := Model.ACTION_TIME
var paused := false
## How long (game minutes) the main character's current action is; 0 when idle.
var action_minutes := 0.0
## The main character is walking: steps play WALK_SPEEDUP times faster on screen (a step
## still costs its game minutes).
var walking := false
const WALK_SPEEDUP := 2.0
var minutes := 8 * 60.0 # day 1, 08:00

var _busy := {}
var _holds := {}


## Back to the start of a new game (the time model chosen stays).
func reset() -> void:
	minutes = 8 * 60.0
	paused = false
	action_minutes = 0.0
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


## Game minutes per real second for an action this long.
static func rate_for(minutes: float) -> float:
	if minutes <= SHORT_ACTION:
		return BASE_RATE
	return minf(MAX_RATE, BASE_RATE * pow(minutes / SHORT_ACTION, RATE_GROWTH))


## How fast time runs right now, compared with the calm base speed (1 = base); 0 when it stands.
func speed() -> float:
	if is_held() or (model == Model.REAL_TIME and paused):
		return 0.0
	if model == Model.ACTION_TIME and _busy.is_empty():
		return 0.0
	return rate_for(action_minutes) * (WALK_SPEEDUP if walking else 1.0) / BASE_RATE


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
	# The days are counted in the codex (tally marks), not on the clock.
	return "%02d:%02d" % [m / 60, m % 60]


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			hold("background")
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			release("background")


func _process(delta: float) -> void:
	if is_held():
		return
	# Action-time: time runs only while someone acts. Real-time: also while idle, at the base rate.
	var rate := 0.0
	match model:
		Model.ACTION_TIME:
			if not _busy.is_empty():
				rate = rate_for(action_minutes)
		Model.REAL_TIME:
			if not paused:
				rate = rate_for(action_minutes)
	if walking:
		rate *= WALK_SPEEDUP
	if rate > 0.0:
		var step := rate * delta
		minutes += step
		ticked.emit(step)
