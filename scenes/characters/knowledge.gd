class_name Knowledge
extends RefCounted
## What a character knows (docs/design/discoveries.md). Each technology is unknown, an idea
## (it exists and why you'd want it), a theory (how it's made) or made (done at least once).
## Triggers move unknown things and ideas to theory: an ingredient in the hands, a place.

signal changed(id: String, state: State)

enum State { UNKNOWN, IDEA, THEORY, MADE }
const STATE_NAMES := {"unknown": State.UNKNOWN, "idea": State.IDEA, "theory": State.THEORY, "made": State.MADE}

## Only what differs from the start of the game: {id: State}.
var states := {}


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


## Opens whatever the character's situation now triggers.
func check(ch: Character, world: World) -> void:
	for id: String in Data.discoveries:
		if state(id) >= State.THEORY:
			continue
		for alternative: Array in Data.discovery(id).get("opens_when", []):
			if alternative.all(func(c: String) -> bool: return _holds(c, ch, world)):
				advance(id, State.THEORY)
				break


func to_save() -> Dictionary:
	return states


func from_save(data: Dictionary) -> void:
	states.clear()
	for id: String in data:
		states[id] = int(data[id])


## One trigger condition: "hold:<item or rope>", "near:<object>", "feet_worn" (barefoot, or
## footwear half worn out).
func _holds(condition: String, ch: Character, world: World) -> bool:
	var parts := condition.split(":")
	match parts[0]:
		"hold":
			if parts[1] == "rope":
				return not ch.inventory.find(ActionRules.is_rope).is_empty()
			return ch.inventory.count(parts[1]) > 0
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
