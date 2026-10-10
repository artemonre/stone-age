class_name Body
extends RefCounted
## Needs, health and conditions. See docs/design/health.md.
## Rates are per game hour; numbers are first guesses, to be set while balancing.

signal message(text: String)
signal conditions_changed

## Body temperature is two-sided: 50 is comfortable, low is cold, high is hot.
const COMFORT := 50.0
## How fast body temperature follows its surroundings, per hour.
const TEMPERATURE_RATE := 12.0
const COLD_LIMIT := 15.0
const HOT_LIMIT := 85.0

## Water empties in about 3 days, food in about a week, rest after about 40 hours awake.
const WATER_PER_HOUR := 100.0 / 72.0
const FOOD_PER_HOUR := 100.0 / 168.0
const REST_PER_HOUR := 100.0 / 40.0
const SLEEP_GAIN := 12.5
const REST_GAIN := 6.0

## Health damage per hour from a need at its limit.
const DAMAGE := {water = 4.0, food = 1.0, rest = 1.5, temperature = 4.0}
const HEAL_RESTING := 3.0
const HEAL_SLEEPING := 4.0
## Needs must stay above this (and temperature inside comfort) for rest to heal.
const HEAL_NEEDS_ABOVE := 25.0

const LOCATIONS := ["head", "body", "left arm", "right arm", "left leg", "right leg"]

var needs := {temperature = COMFORT, water = 100.0, food = 100.0, rest = 100.0}
var health := 100.0
## [{type, severity, location, hours, cleaned, bandaged, infected}]
var conditions: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _warned_dying := false


func _init() -> void:
	_rng.randomize()


## ctx: {target_temperature, resting, sleeping, rest_bonus}
func tick(minutes: float, ctx: Dictionary) -> void:
	var hours := minutes / 60.0
	var resting: bool = ctx.get("resting", false) or ctx.get("sleeping", false)

	var target: float = ctx.get("target_temperature", COMFORT)
	needs.temperature = move_toward(needs.temperature, target, TEMPERATURE_RATE * hours)
	needs.water = maxf(0.0, needs.water - WATER_PER_HOUR * _multiplier("water_multiplier") * _heat_factor() * hours)
	needs.food = maxf(0.0, needs.food - FOOD_PER_HOUR * hours)
	if ctx.get("sleeping", false):
		needs.rest = minf(100.0, needs.rest + SLEEP_GAIN * ctx.get("rest_bonus", 1.0) * hours)
	elif ctx.get("resting", false):
		needs.rest = minf(100.0, needs.rest + REST_GAIN * ctx.get("rest_bonus", 1.0) * hours)
	else:
		needs.rest = maxf(0.0, needs.rest - REST_PER_HOUR * _multiplier("rest_multiplier") * hours)

	var damage := 0.0
	for need: String in ["water", "food", "rest"]:
		if needs[need] <= 0.0:
			damage += DAMAGE[need]
	if needs.temperature <= COLD_LIMIT or needs.temperature >= HOT_LIMIT:
		damage += DAMAGE.temperature
	damage += _tick_conditions(hours, resting)
	health -= damage * hours

	if resting and conditions.is_empty() and _needs_fine():
		health += (HEAL_SLEEPING if ctx.get("sleeping", false) else HEAL_RESTING) * hours
	health = clampf(health, 1.0, 100.0)
	# Death is not part of the game yet: health stops at 1.
	if health <= 1.0 and not _warned_dying:
		_warned_dying = true
		message.emit("You are dying. (Death comes later: for now health stays at 1.)")
	elif health > 20.0:
		_warned_dying = false


func spend(costs: Dictionary) -> void:
	for need: String in costs:
		needs[need] = clampf(needs[need] - float(costs[need]), 0.0, 100.0)


func restore(gains: Dictionary) -> void:
	for need: String in gains:
		needs[need] = clampf(needs[need] + float(gains[need]), 0.0, 100.0)


func add_condition(type: String, location := "") -> Dictionary:
	var def: Dictionary = Data.conditions[type]
	if location.is_empty():
		match type:
			"fracture_arm":
				location = ["left arm", "right arm"][_rng.randi() % 2]
			"fracture_leg":
				location = ["left leg", "right leg"][_rng.randi() % 2]
			"wound", "deep_wound":
				location = LOCATIONS[_rng.randi() % LOCATIONS.size()]
	var existing := find(type)
	if not existing.is_empty() and location.is_empty():
		existing.severity = minf(3.0, existing.severity + float(def.start) / 2.0)
		conditions_changed.emit()
		return existing
	var c := {type = type, severity = float(def.start), location = location, hours = 0.0,
		cleaned = false, bandaged = false, infected = false}
	conditions.append(c)
	conditions_changed.emit()
	return c


func find(type: String) -> Dictionary:
	for c in conditions:
		if c.type == type:
			return c
	return {}


## Wounds that still need cleaning or bandaging.
func wounds(needing: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for c in conditions:
		if c.type in ["wound", "deep_wound"] and not c[needing]:
			result.append(c)
	return result


func is_bleeding() -> bool:
	for c in conditions:
		if Data.conditions[c.type].has("bleed_per_hour") and not c.bandaged:
			return true
	return false


func walk_multiplier() -> float:
	var m := 1.0
	for c in conditions:
		m = maxf(m, float(Data.conditions[c.type].get("walk_multiplier", 1.0)))
	return m


func blocked_hands() -> int:
	for c in conditions:
		if Data.conditions[c.type].get("blocks_hand", false):
			return 1
	return 0


static func severity_name(severity: float) -> String:
	if severity < 1.0:
		return "mild"
	return "serious" if severity < 2.0 else "critical"


func temperature_name() -> String:
	var t: float = needs.temperature
	if t <= COLD_LIMIT:
		return "freezing"
	if t < 35.0:
		return "cold"
	if t >= HOT_LIMIT:
		return "overheating"
	return "hot" if t > 65.0 else "comfortable"


func _needs_fine() -> bool:
	return needs.water > HEAL_NEEDS_ABOVE and needs.food > HEAL_NEEDS_ABOVE \
		and needs.temperature > 35.0 and needs.temperature < 65.0


## Hot bodies lose water faster.
func _heat_factor() -> float:
	return 1.5 if needs.temperature > 65.0 else 1.0


func _multiplier(key: String) -> float:
	var m := 1.0
	for c in conditions:
		m *= float(Data.conditions[c.type].get(key, 1.0))
	return m


## Worsens or heals each condition; returns health damage per hour.
func _tick_conditions(hours: float, resting: bool) -> float:
	var damage := 0.0
	var healed: Array[Dictionary] = []
	var infections := 0
	for c in conditions:
		var def: Dictionary = Data.conditions[c.type]
		c.hours += hours
		damage += float(def.get("health_per_hour", 0.0)) * c.severity
		if def.has("bleed_per_hour") and not c.bandaged:
			damage += float(def.bleed_per_hour)

		var can_heal: bool = not (def.get("heals_only_bandaged", false) and not c.bandaged)
		if def.has("heal_needs_water") and needs.water < float(def.heal_needs_water):
			can_heal = false
		var change := 0.0
		if can_heal:
			change -= float(def.get("heal_resting" if resting else "heal", 0.0))
			if c.bandaged:
				change *= 1.5
		if change == 0.0:
			change += float(def.get("worsen", 0.0))
		c.severity = clampf(c.severity + change * hours, 0.0, 3.0)

		if def.has("infection_after_hours") and not c.cleaned and not c.infected \
				and c.hours > float(def.infection_after_hours):
			var chance := 1.0 - pow(1.0 - float(def.infection_chance_per_hour), hours)
			if _rng.randf() < chance:
				c.infected = true
				infections += 1
		if c.severity <= 0.0:
			healed.append(c)
	for c in healed:
		conditions.erase(c)
		message.emit("%s has healed." % Data.conditions[c.type].name)
	for i in infections:
		add_condition("infection")
		message.emit("A wound got infected.")
	if not healed.is_empty():
		conditions_changed.emit()
	return damage
