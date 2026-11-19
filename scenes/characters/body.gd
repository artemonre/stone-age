class_name Body
extends RefCounted
## Needs, health and conditions. See docs/design/health.md.
## Rates are per game hour; numbers are first guesses, to be set while balancing.

signal message(text: String)
signal conditions_changed
signal died(cause: String)

## Body temperature is two-sided: 50 is comfortable, low is cold, high is hot.
const COMFORT := 50.0
## How fast body temperature follows its surroundings, per hour.
const TEMPERATURE_RATE := 12.0
const COLD_LIMIT := 15.0
const HOT_LIMIT := 85.0
## Warnings come this close to the limits, once, until the body is well away from them again.
const COLD_WARNING := 25.0
const HOT_WARNING := 75.0

## Water empties in about 3 days, food in about a week, rest after about 40 hours awake.
const WATER_PER_HOUR := 100.0 / 72.0
## Asleep the body burns and loses less: hunger and thirst go this much slower.
const SLEEP_NEEDS := 0.6
## Hunger (docs/design/health.md): the first half of the food bar empties in about a day,
## the second half in about three more. Then the days without food count: very hungry from
## the empty bar, starving STARVING_AFTER hours later, death after STARVE_DEATH hours (three
## weeks without food in all).
const FOOD_FIRST_HALF_HOURS := 24.0
const FOOD_SECOND_HALF_HOURS := 72.0
const STARVING_AFTER := 72.0
const STARVE_DEATH := 408.0
enum Hunger { FED, HUNGRY, VERY_HUNGRY, STARVING }
const HUNGER := [
	{},
	{name = "Hungry", hint = "Eat something soon.", filling = 0.9},
	{name = "Very hungry", hint = "Weak: hard work tires you more, you feel the cold, health slowly drops. Sleep still heals.", filling = 0.8},
	{name = "Starving", hint = "Health drops faster and sleep no longer heals. Eat now.", filling = 0.7},
]
## Health lost per hour while very hungry and while starving.
## While sleeping, every kind of health loss is this much slower.
const SLEEP_DAMAGE := 0.5
const HUNGER_DAMAGE := {2: 0.15, 3: 0.35}
## Very hungry and starving: hard work costs this much more rest, the body feels this much colder.
const WEAK_REST := 1.5
const WEAK_COLD := 5.0
const REST_PER_HOUR := 100.0 / 40.0
const SLEEP_GAIN := 12.5
const REST_GAIN := 6.0
## Hard physical work (chopping, building) makes you thirsty this much faster; walking a little.
const HARD_WORK_WATER := 2.0
const WALK_WATER := 1.15

## Health damage per hour from a need at its limit.
const DAMAGE := {water = 4.0, rest = 1.5, temperature = 4.0}
const HEAL_RESTING := 3.0
const HEAL_SLEEPING := 4.0
## Needs must stay above this (and temperature inside comfort) for rest to heal.
const HEAL_NEEDS_ABOVE := 25.0

## A need below this is low: a warning, and a thought bubble now and then.
const NEED_LOW := 25.0
## Below this health the player is warned that death is near.
const DYING_BELOW := 15.0
## What a death is blamed on, by damage source.
const CAUSES := {
	water = "thirst", food = "hunger", rest = "exhaustion", cold = "the cold", heat = "heatstroke",
	wound = "your wounds", deep_wound = "blood loss", infection = "infection",
	stomach = "illness", poisoned = "poisoning",
}

const LOCATIONS := ["head", "body", "left arm", "right arm", "left leg", "right leg"]
const FRACTURES := ["fracture_arm", "fracture_leg"]

var needs := {temperature = COMFORT, water = 100.0, food = 100.0, rest = 100.0}
var health := 100.0
## X-man mode: no health at all, nothing can kill. Everything else works as usual.
var immortal := false
var dead := false
## Hours with an empty food bar since the last meal.
var starve_hours := 0.0
## [{type, severity, location, hours, cleaned, bandaged, infected}]
var conditions: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _warned_dying := false
var _warned_cold := false
var _warned_hot := false
var _warned_thirst := false
var _warned_tired := false


func _init() -> void:
	_rng.randomize()


## ctx: {target_temperature, resting, sleeping, rest_bonus, hard}
func tick(minutes: float, ctx: Dictionary) -> void:
	var hours := minutes / 60.0
	var resting: bool = ctx.get("resting", false) or ctx.get("sleeping", false)

	var stage_before := hunger()
	var weak := stage_before >= Hunger.VERY_HUNGRY
	var target: float = ctx.get("target_temperature", COMFORT) - (WEAK_COLD if weak else 0.0)
	needs.temperature = move_toward(needs.temperature, target, TEMPERATURE_RATE * hours)
	_warn_temperature()
	_warn_needs()
	var asleep: float = SLEEP_NEEDS if ctx.get("sleeping", false) else 1.0
	var work: float = HARD_WORK_WATER if ctx.get("hard", false) else (WALK_WATER if ctx.get("walking", false) else asleep)
	needs.water = maxf(0.0, needs.water - WATER_PER_HOUR * work * _multiplier("water_multiplier") * _heat_factor() * hours)
	var per_hour := 50.0 / (FOOD_FIRST_HALF_HOURS if needs.food > 50.0 else FOOD_SECOND_HALF_HOURS)
	needs.food = maxf(0.0, needs.food - per_hour * asleep * hours)
	if needs.food <= 0.0:
		starve_hours += hours
	if hunger() != stage_before:
		_on_hunger_changed()
	if ctx.get("sleeping", false):
		needs.rest = minf(100.0, needs.rest + SLEEP_GAIN * ctx.get("rest_bonus", 1.0) * hours)
	elif ctx.get("resting", false):
		needs.rest = minf(100.0, needs.rest + REST_GAIN * ctx.get("rest_bonus", 1.0) * hours)
	else:
		needs.rest = maxf(0.0, needs.rest - REST_PER_HOUR * _multiplier("rest_multiplier") * hours)

	# Health damage per hour, by source, so a death has a cause.
	var damage := {}
	for need: String in ["water", "rest"]:
		if needs[need] <= 0.0:
			damage[need] = DAMAGE[need]
	if HUNGER_DAMAGE.has(hunger()):
		damage.food = HUNGER_DAMAGE[hunger()]
	if needs.temperature <= COLD_LIMIT:
		damage.cold = DAMAGE.temperature
	elif needs.temperature >= HOT_LIMIT:
		damage.heat = DAMAGE.temperature
	damage.merge(_tick_conditions(hours, ctx))
	if immortal or dead:
		return
	if starve_hours >= STARVE_DEATH:
		dead = true
		died.emit(CAUSES.food)
		return
	var total := 0.0
	for source: String in damage:
		total += damage[source]
	if ctx.get("sleeping", false):
		total *= SLEEP_DAMAGE
	health -= total * hours

	# Very hungry: of resting and sleeping, only sleep heals ("sleeping over hunger");
	# starving: sleep doesn't heal either. (Other healing, like medicine later, isn't blocked.)
	var sleeping: bool = ctx.get("sleeping", false)
	var can_heal := hunger() < Hunger.VERY_HUNGRY or (hunger() == Hunger.VERY_HUNGRY and sleeping)
	if resting and can_heal and conditions.is_empty() and _needs_fine():
		health += (HEAL_SLEEPING if sleeping else HEAL_RESTING) * hours
	health = clampf(health, 0.0, 100.0)
	if health <= 0.0:
		dead = true
		died.emit(_cause(damage))
	elif health <= DYING_BELOW and not _warned_dying:
		_warned_dying = true
		message.emit("You are dying. Deal with what's hurting you, now.")
	elif health > DYING_BELOW * 2.0:
		_warned_dying = false


func to_save() -> Dictionary:
	return {needs = needs, health = health, conditions = conditions, immortal = immortal, starve_hours = starve_hours}


func from_save(data: Dictionary) -> void:
	needs = data.needs
	health = data.health
	immortal = data.get("immortal", false)
	starve_hours = float(data.get("starve_hours", 0.0))
	conditions.clear()
	for c: Dictionary in data.conditions:
		conditions.append(c)
	conditions_changed.emit()


func _cause(damage: Dictionary) -> String:
	var worst := ""
	for source: String in damage:
		if worst.is_empty() or damage[source] > damage[worst]:
			worst = source
	return CAUSES.get(worst, "your injuries")


## The most pressing need, as an icon for a thought bubble; empty when all is fine.
func urgent_need() -> String:
	if needs.water < NEED_LOW:
		return "drink"
	if hunger() >= Hunger.VERY_HUNGRY:
		return "food"
	if needs.temperature <= COLD_WARNING or needs.temperature >= HOT_WARNING:
		return "temperature"
	if needs.rest < NEED_LOW:
		return "sleep"
	return ""


func _warn_needs() -> void:
	if needs.water < NEED_LOW and not _warned_thirst:
		_warned_thirst = true
		message.emit("You're thirsty. Find water soon.")
	elif needs.water > NEED_LOW + 15.0:
		_warned_thirst = false
	if needs.rest < NEED_LOW and not _warned_tired:
		_warned_tired = true
		message.emit("You're exhausted. Rest or sleep.")
	elif needs.rest > NEED_LOW + 15.0:
		_warned_tired = false


func _warn_temperature() -> void:
	var t: float = needs.temperature
	if t <= COLD_WARNING and not _warned_cold:
		_warned_cold = true
		message.emit("You're shivering. Get dry, find shelter or a fire.")
	elif t > COLD_WARNING + 10.0:
		_warned_cold = false
	if t >= HOT_WARNING and not _warned_hot:
		_warned_hot = true
		message.emit("You're overheating. Find shade and drink.")
	elif t < HOT_WARNING - 10.0:
		_warned_hot = false


## Pays for an action; a very hungry body tires faster.
func spend(costs: Dictionary) -> void:
	for need: String in costs:
		var cost := float(costs[need])
		if need == "rest" and hunger() >= Hunger.VERY_HUNGRY:
			cost *= WEAK_REST
		needs[need] = clampf(needs[need] - cost, 0.0, 100.0)


## Eats food worth `amount`; a hungry body takes a little less from it.
func eat(amount: float) -> void:
	var stage := hunger()
	var filling: float = HUNGER[stage].get("filling", 1.0)
	needs.food = clampf(needs.food + amount * filling, 0.0, 100.0)
	if needs.food > 0.0:
		starve_hours = 0.0
	if hunger() != stage:
		_on_hunger_changed()


## Thirst shown as a condition: {name, hint}, or {} when not thirsty.
func thirst() -> Dictionary:
	if needs.water > 50.0:
		return {}
	if needs.water > NEED_LOW:
		return {name = "Thirsty", hint = "Drink something soon."}
	return {name = "Very thirsty", hint = "Thirst weakens you fast. Drink now."}


func hunger() -> Hunger:
	if needs.food > 50.0:
		return Hunger.FED
	if needs.food > 0.0:
		return Hunger.HUNGRY
	return Hunger.STARVING if starve_hours >= STARVING_AFTER else Hunger.VERY_HUNGRY


func _on_hunger_changed() -> void:
	match hunger():
		Hunger.HUNGRY:
			message.emit("You're hungry.")
		Hunger.VERY_HUNGRY:
			message.emit("You're very hungry. You feel weak and cold.")
		Hunger.STARVING:
			message.emit("You're starving. Eat something, now.")
	conditions_changed.emit()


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
		# Catching it again while it lasts makes it worse, up to the condition's limit.
		existing.severity = minf(float(def.get("max_severity", 3.0)), existing.severity + float(def.start) / 2.0)
		message.emit("%s gets worse." % def.name)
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


## Broken bones without a splint (a splint is kept as "bandaged", the injury's treatment).
func unsplinted() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for c in conditions:
		if c.type in FRACTURES and not c.bandaged:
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


## Whether the body is looked after well enough for a condition to heal at its best.
func _good_for(when: Dictionary, hard: bool) -> bool:
	if when.get("no_hard_work", false) and hard:
		return false
	return needs.water > float(when.get("water_above", 0.0)) and needs.rest > float(when.get("rest_above", 0.0))


## How a condition is going: "getting better · about 18 h left", "getting worse", "not changing".
static func trend_text(c: Dictionary) -> String:
	var rate := float(c.get("rate", 0.0))
	if rate > 0.0:
		return "getting worse"
	if rate == 0.0:
		return "not healing" if Data.conditions[c.type].get("injury", false) else "not changing"
	var hours := float(c.severity) / -rate
	if hours >= 48.0:
		return "getting better · about %d days left" % roundi(hours / 24.0)
	return "getting better · about %d h left" % maxi(1, roundi(hours))


func _needs_fine() -> bool:
	return needs.water > HEAL_NEEDS_ABOVE \
		and needs.temperature > 35.0 and needs.temperature < 65.0


## Hot bodies lose water faster.
func _heat_factor() -> float:
	return 1.5 if needs.temperature > 65.0 else 1.0


func _multiplier(key: String) -> float:
	var m := 1.0
	for c in conditions:
		m *= float(Data.conditions[c.type].get(key, 1.0))
	return m


## Whether the injured part counts as resting. A splinted leg rests whenever the character
## isn't walking, a splinted arm whenever there is no hard work; without a splint only sleep counts.
func _rested_for(def: Dictionary, c: Dictionary, resting: bool, sleeping: bool, hard: bool, walking: bool) -> bool:
	match def.get("rests_when_treated", ""):
		"not_walking":
			return not walking if c.bandaged else sleeping
		"no_hard_work":
			return not (hard and not walking) if c.bandaged else sleeping
	return resting


## Worsens or heals each condition; returns health damage per hour by condition type.
## Each condition keeps its current rate of change ("rate", severity per hour) for the UI.
func _tick_conditions(hours: float, ctx: Dictionary) -> Dictionary:
	var sleeping: bool = ctx.get("sleeping", false)
	var resting: bool = ctx.get("resting", false) or sleeping
	var hard: bool = ctx.get("hard", false)
	var walking: bool = ctx.get("walking", false)
	var damage := {}
	var healed: Array[Dictionary] = []
	var infections := 0
	for c in conditions:
		var def: Dictionary = Data.conditions[c.type]
		c.hours += hours
		var hurt: float = float(def.get("health_per_hour", 0.0)) * c.severity
		if def.has("bleed_per_hour") and not c.bandaged:
			hurt += float(def.bleed_per_hour)
		if hurt > 0.0:
			damage[c.type] = damage.get(c.type, 0.0) + hurt

		var can_heal: bool = not (def.get("heals_only_bandaged", false) and not c.bandaged)
		if def.has("heal_needs_water") and needs.water < float(def.heal_needs_water):
			can_heal = false
		if def.has("heal_needs_rest") and needs.rest < float(def.heal_needs_rest):
			can_heal = false
		var rested := _rested_for(def, c, resting, sleeping, hard, walking)
		# Serious injuries heal only while the body part rests.
		if def.get("injury", false) and not rested:
			can_heal = false
		var change := 0.0
		if can_heal:
			if def.has("heal_good") and _good_for(def.get("good_when", {}), hard):
				change -= float(def.heal_good)
			else:
				change -= float(def.get("heal_resting" if rested and def.has("heal_resting") else "heal", 0.0))
			if c.bandaged:
				change *= float(def.get("bandage_speeds", 1.0))
		if change == 0.0:
			change += float(def.get("worsen", 0.0))
		c.rate = change
		c.severity = clampf(c.severity + change * hours, 0.0, float(def.get("max_severity", 3.0)))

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
