class_name Knowledge
extends RefCounted
## What a character knows (docs/design/discoveries.md). Each technology is unknown, an idea
## (it exists and why you'd want it), a theory (how it's made) or made (done at least once).
## Triggers move unknown things and ideas to theory: an ingredient in the hands, a place.

signal changed(id: String, state: State)
## Something new about the island went into the codex.
signal noticed(id: String)

enum State { UNKNOWN, IDEA, THEORY, MADE }
const STATE_NAMES := {"unknown": State.UNKNOWN, "idea": State.IDEA, "theory": State.THEORY, "made": State.MADE}

## Only what differs from the start of the game: {id: State}.
var states := {}
## The island's codex entries seen so far: {id: true}.
var seen := {}
## The real stories found (data/codex.json stories): {id: true}.
var stories := {}
## A real story opened in the codex.
signal story_found(id: String)


func state(id: String) -> State:
	if states.has(id):
		return states[id]
	return STATE_NAMES.get(Data.discovery(id).get("start", "theory"), State.THEORY)


## Known well enough to do it.
func knows(id: String) -> bool:
	return state(id) >= State.THEORY


func advance(id: String, to: State) -> void:
	if to <= state(id):
		return
	states[id] = to
	changed.emit(id, to)


## Whether an action may be offered: actions no technology lists are always known.
func knows_action(action: String) -> bool:
	var id := Data.discovery_of_action(action)
	return id.is_empty() or knows(id)


## Opens whatever the character's situation now triggers: technologies, and real stories.
func check(ch: Character, world: World) -> void:
	for id: String in Data.codex.get("stories", {}):
		if stories.has(id):
			continue
		for alternative: Array in Data.codex.stories[id].when:
			if alternative.all(func(c: String) -> bool: return _holds(c, ch, world)):
				stories[id] = true
				story_found.emit(id)
				break
	for id: String in Data.discoveries:
		if state(id) >= State.THEORY:
			continue
		for alternative: Array in Data.discovery(id).get("opens_when", []):
			if alternative.all(func(c: String) -> bool: return _holds(c, ch, world)):
				advance(id, State.THEORY)
				break


## Looking at a hex: what it shows ("object:palm", "resource:crabs"...) goes into the codex.
func notice(keys: Array) -> void:
	for id: String in Data.codex.island:
		if seen.has(id):
			continue
		for key: String in Data.codex.island[id].from:
			if key in keys:
				seen[id] = true
				noticed.emit(id)
				break


func to_save() -> Dictionary:
	return {states = states, seen = seen, stories = stories}


func from_save(data: Dictionary) -> void:
	states.clear()
	seen.clear()
	# Older saves kept only the states.
	var saved: Dictionary = data.get("states", {}) if data.has("states") else data
	for id: String in saved:
		states[id] = int(saved[id])
	for id: String in data.get("seen", {}):
		seen[id] = true
	stories.clear()
	for id: String in data.get("stories", {}):
		stories[id] = true


## One trigger condition: "hold:<item or rope>", "near:<object>", "feet_worn" (barefoot, or
## footwear half worn out).
## Whether a condition holds now (discoveries' and quests' conditions).
func holds(condition: String, ch: Character, world: World) -> bool:
	return _holds(condition, ch, world)


func _holds(condition: String, ch: Character, world: World) -> bool:
	var parts := condition.split(":")
	match parts[0]:
		"made":
			return state(parts[1]) == State.MADE
		"built":
			return world.has_object_of(parts[1])
		"raft":
			return world.raft_has(parts[1])
		"day":
			return GameClock.day() >= int(parts[1])
		"has":
			return ch.inventory.count(parts[1]) >= int(parts[2])
		"at_target":
			var t: Variant = ch.quests.targets.get(parts[1])
			return t != null and ch.cell == Vector2i(int(t[0]), int(t[1]))
		"sailed":
			return false
		"hold":
			if parts[1] == "rope":
				return not ch.inventory.find(ActionRules.is_rope).is_empty()
			if parts[1] == "container":
				return not ch.inventory.find(ActionRules.is_container).is_empty()
			if parts[1] == "cloth":
				return not ch.inventory.find(ActionRules.is_cloth).is_empty()
			return ch.inventory.count(parts[1]) > 0
		"knows":
			return knows(parts[1])
		"missed":
			return int(ch.practice.get(parts[1], 0)) >= int(parts[2])
		"caught":
			return int(ch.practice.get(parts[1] + "_hits", 0)) >= int(parts[2])
		"done":
			return int(ch.practice.get(parts[1], 0)) >= int(parts[2])
		"hold_untreated":
			# Holding this container with water that isn't safe yet (spring) or rainwater.
			return not ch.inventory.find(func(s: Dictionary) -> bool:
				return s.id == parts[1] and s.data.get("water", "") in ["stream", "rain"]).is_empty()
		"raining":
			return Weather.raining
		"in_water":
			return world.terrain_at(ch.cell) == "shallow"
		"near_fire":
			return world.lit_fire_near(ch.cell) != null
		"hold_water":
			return not ch.inventory.find(ActionRules.has_water).is_empty()
		"near":
			for c in [ch.cell] + world.neighbors(ch.cell):
				var obj := world.object_at(c)
				if obj and obj.type == parts[1]:
					return true
			return false
		"feet_worn":
			var feet = ch.inventory.worn.get("feet")
			if feet == null:
				return true
			var lasts := float(Data.item(feet.id).get("lasts_steps", 0.0))
			return lasts > 0.0 and float(feet.data.get("used", 0.0)) >= lasts / 2.0
	return false
