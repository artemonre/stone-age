class_name Quests
extends RefCounted
## The character's quests (docs/design/endings.md, tutorial.md), from data/quests.json. A quest
## is a list of steps; a step opens when the steps it waits for ("after") are done, and is done
## when one of its "when" alternatives holds (each a list of conditions that must all hold, as
## in discoveries). A step may have "parts" (each {label, when}), done one by one and kept once
## done; the step is done when all its parts are. When a quest is done, the quests that start
## after it begin.

## A quest began (its intro card, if any, is shown).
signal started(quest: String)
## A step opened: its thought and hint apply now.
signal step_opened(quest: String, step: String)
signal step_done(quest: String, step: String)
signal finished(quest: String)

## Quests going on and done, and the steps and parts done: "quest/step", "quest/step/part".
var active: Array = []
var done: Array = []
var _done_steps := {}
var _opened := {}
## The hexes highlights point at, picked once: {"quest/step" or "quest/step/part": [x, y]}.
var targets := {}


func start(id: String) -> void:
	if id in active or id in done or not Data.quests.has(id):
		return
	active.append(id)
	started.emit(id)


func is_step_done(quest: String, step: String) -> bool:
	return _done_steps.has(quest + "/" + step)


func is_part_done(quest: String, step: String, part: int) -> bool:
	return _done_steps.has("%s/%s/%d" % [quest, step, part])


## A step is open when all the steps it waits for are done (and it isn't done itself).
func is_step_open(quest: String, step: Dictionary) -> bool:
	if is_step_done(quest, step.id):
		return false
	for before: String in step.get("after", []):
		if not is_step_done(quest, before):
			return false
	return true


## The steps open now across the active quests: [{quest, step}].
func open_steps() -> Array:
	var result := []
	for quest: String in active:
		for step: Dictionary in Data.quests[quest].steps:
			if is_step_open(quest, step):
				result.append({quest = quest, step = step})
	return result


## What the first open step (or its first part not done) wants highlighted: {key, spec}, or {}.
func current_highlight() -> Dictionary:
	for entry: Dictionary in open_steps():
		var step: Dictionary = entry.step
		var key: String = entry.quest + "/" + step.id
		var parts: Array = step.get("parts", [])
		for i in parts.size():
			if not is_part_done(entry.quest, step.id, i):
				if parts[i].has("highlight"):
					return {key = "%s/%d" % [key, i], spec = parts[i].highlight}
				break
		if step.has("highlight"):
			return {key = key, spec = step.highlight}
		return {}
	return {}


## Marks what now holds as done; opens and finishes in turn.
func check(ch: Character, world: World) -> void:
	var changed := true
	# Finishing a step may open the next, which may already hold: go round until nothing changes.
	while changed:
		changed = false
		for quest: String in active.duplicate():
			var steps: Array = Data.quests[quest].steps
			for step: Dictionary in steps:
				if not is_step_open(quest, step):
					continue
				var key: String = quest + "/" + step.id
				if not _opened.has(key):
					_opened[key] = true
					for discovery: String in step.get("opens", []):
						ch.knowledge.advance(discovery, Knowledge.State.THEORY)
					step_opened.emit(quest, step.id)
				if _step_holds(quest, step, ch, world):
					_done_steps[key] = true
					step_done.emit(quest, step.id)
					changed = true
			if steps.all(func(s: Dictionary) -> bool: return is_step_done(quest, s.id)):
				active.erase(quest)
				done.append(quest)
				finished.emit(quest)
				for next: String in Data.quests:
					if Data.quests[next].get("start", "") == "after:" + quest:
						start(next)
				changed = true


func _step_holds(quest: String, step: Dictionary, ch: Character, world: World) -> bool:
	var parts: Array = step.get("parts", [])
	if parts.is_empty():
		return _any_holds(step.get("when", []), ch, world)
	var all := true
	for i in parts.size():
		var key := "%s/%s/%d" % [quest, step.id, i]
		if _done_steps.has(key):
			continue
		if _any_holds(parts[i].when, ch, world):
			_done_steps[key] = true
		else:
			all = false
	return all


## One of the alternatives holds: each a list of conditions that must all hold.
func _any_holds(alternatives: Array, ch: Character, world: World) -> bool:
	for alternative: Array in alternatives:
		if alternative.all(func(c: String) -> bool: return ch.knowledge.holds(c, ch, world)):
			return true
	return false


func to_save() -> Dictionary:
	return {active = active, done = done, steps = _done_steps.keys(), opened = _opened.keys(), targets = targets}


func from_save(data: Dictionary) -> void:
	active = data.get("active", [])
	done = data.get("done", [])
	_done_steps.clear()
	for key: String in data.get("steps", []):
		_done_steps[key] = true
	_opened.clear()
	for key: String in data.get("opened", []):
		_opened[key] = true
	targets = data.get("targets", {})
