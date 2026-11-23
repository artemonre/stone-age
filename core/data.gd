extends Node
## Game content loaded from the data files: items, actions and conditions.

const WATER_NAMES := {
	"": "empty",
	"sealed": "sealed water",
	"stream": "pool water, untreated",
	"sea": "seawater",
	"boiled": "boiled water",
	"rain": "rainwater",
	"ginger_tea": "ginger tea",
}

const WET_NAMES := ["dry", "damp", "soaked"]
const SIZE_NAMES := {"tiny": "Tiny", "small": "Small", "medium": "Medium", "large": "Large", "drag": "Very large"}
## A tool below this sharpness is dull, a handle below this firmness is loose (docs/design/discoveries.md).
const DULL_BELOW := 50.0
const LOOSE_BELOW := 50.0

var items := {}
var actions := {}
var conditions := {}
var descriptions := {}
## Technologies (data/discoveries.json), and which technology each action belongs to.
var discoveries := {}
## Recipes for the Make tab, by id: {discovery, name, action, uses, tools, lashing, gives}.
var recipes := {}
## The island's codex entries and topic names (data/codex.json).
var codex := {}
## The light story: the opening lines and the phone's messages (data/story.json).
var story := {}
## Quests and their steps (data/quests.json).
var quests := {}
## Categories in the hex menu (data/menus.json): {id: {label, icon, actions}}.
var menu_groups := {}
## A hex's main action (one tap) is the first of these it offers (data/menus.json).
var main_actions: Array[String] = []
var _action_discovery := {}
var _action_group := {}


func _init() -> void:
	items = _load("res://data/items.json")
	actions = _load("res://data/actions.json")
	conditions = _load("res://data/conditions.json")
	descriptions = _load("res://data/descriptions.json")
	codex = _load("res://data/codex.json")
	story = _load("res://data/story.json")
	quests = _load("res://data/quests.json")
	quests.erase("_about")
	var menus := _load("res://data/menus.json")
	menu_groups = menus.groups
	main_actions.assign(menus.main)
	for group: String in menu_groups:
		for action_id: String in menu_groups[group].actions:
			_action_group[action_id] = group
	var all := _load("res://data/discoveries.json")
	for id: String in all:
		if id.begins_with("_"):
			continue
		discoveries[id] = all[id]
		for action: String in all[id].get("actions", []):
			_action_discovery[action] = id
		var makes: Array = [all[id].make] if all[id].has("make") else []
		makes.append_array(all[id].get("more_makes", []))
		for make: Dictionary in makes:
			var recipe := make.duplicate()
			recipe.discovery = id
			if not recipe.has("name"):
				recipe.name = all[id].name
			recipes[make.get("id", id)] = recipe
			_action_discovery[make.action] = id


## The hex-menu category an action belongs to, or "" if none.
func group_of(action_id: String) -> String:
	return _action_group.get(action_id, "")


func item(id: String) -> Dictionary:
	return items.get(id, {})


func action(id: String) -> Dictionary:
	return actions.get(id, {})


func discovery(id: String) -> Dictionary:
	return discoveries.get(id, {})


func recipe(id: String) -> Dictionary:
	return recipes.get(id, {})


## The technology an action needs; empty if anyone can do it.
func discovery_of_action(action_id: String) -> String:
	return _action_discovery.get(action_id, "")


## A new stack of items: {id, count, data}.
func stack(id: String, count := 1, data := {}) -> Dictionary:
	return {id = id, count = count, data = data.duplicate(true)}


## Stacks merge only when they are the same item in the same state. Keys starting with "_"
## are progress (drying, getting wet) and don't keep stacks apart.
func stackable(a: Dictionary, b: Dictionary) -> bool:
	return a.id == b.id and _state(a.data) == _state(b.data)


## How wet a stack is: 0 dry, 1 damp, 2 soaked. (Old saves and maps used true for soaked.)
func wetness(s: Dictionary) -> int:
	var wet = s.data.get("wet", 0)
	if wet is bool:
		return 2 if wet else 0
	return int(wet)


func set_wetness(s: Dictionary, level: int) -> void:
	if level <= 0:
		s.data.erase("wet")
	else:
		s.data.wet = level


## Two stacks become one: the result is as old as the older of them (food goes off sooner).
func merge_age(into: Dictionary, other: Dictionary) -> void:
	var age := maxf(float(into.data.get("_age", 0.0)), float(other.data.get("_age", 0.0)))
	if age > 0.0:
		into.data._age = age


## How big a thing is: "Small".
func size_text(id: String) -> String:
	var size: String = item(id).get("size", "medium")
	return SIZE_NAMES.get(size, size.capitalize())


## What a thing is, for the player; a bag also says how many things it holds.
func description(id: String) -> String:
	var def := item(id)
	var text: String = def.get("description", "")
	if def.has("bag_slots"):
		text += " Holds %d things." % int(def.bag_slots)
	return text.strip_edges()


## How spoiled food looks and smells, by how much of its keeping time has passed (no number
## shown). When the time is up it is gone. Empty while it's fresh.
const SPOIL_STAGES := [[0.9, "Looks bad: it's about to go off."], [0.75, "Has a weird smell."], [0.5, "Doesn't smell quite fresh."]]


func freshness(s: Dictionary) -> String:
	var days := float(item(s.id).get("decay_days", 0.0))
	if days <= 0.0:
		return ""
	var spent := float(s.get("data", {}).get("_age", 0.0)) / (days * GameClock.MINUTES_PER_DAY)
	for stage: Array in SPOIL_STAGES:
		if spent >= float(stage[0]):
			return stage[1]
	return ""


## Food: things that can be eaten. Only food spoils in the hands and in storage.
func is_food(id: String) -> bool:
	return item(id).has("eat")


func max_stack(id: String) -> int:
	return int(item(id).get("stack", 1))


## The display name of a stack, with its state: "Water bottle (boiled water)",
## "Blanket (soaked · dry in ~3 h)", "Branches (damp · getting wet)".
func stack_name(s: Dictionary) -> String:
	var def := item(s.id)
	var text: String = def.get("name", s.id)
	var data: Dictionary = s.get("data", {})
	if def.has("capacity"):
		text += " (%s)" % WATER_NAMES.get(data.get("water", ""), "empty")
	var wet := wetness(s)
	if wet > 0 or data.has("_wetting"):
		var state: String = WET_NAMES[wet]
		if data.has("_wetting") and wet < 2:
			state += " · getting wet"
		elif data.has("_eta"):
			state += " · dry in ~%d h" % maxi(1, ceili(float(data._eta) / 60.0))
		text += " (%s)" % state
	if data.has("uses"):
		text += " (%d uses)" % int(data.uses)
	if def.has("lasts_steps"):
		text += " (%d%%)" % ceili(100.0 * (1.0 - float(data.get("used", 0.0)) / float(def.lasts_steps)))
	if data.has("battery"):
		text += " (%s)" % phone_state(s)
		if data.get("light", false):
			text += " (flashlight)"
	if float(data.get("lit", 0.0)) > 0.0:
		text += " (burning, ~%d min)" % ceili(float(data.lit))
	if def.has("tool"):
		var state: Array[String] = ["sharp" if float(data.get("sharp", 100.0)) >= DULL_BELOW else ("dull" if def.tool == "axe" else "blunt")]
		if def.get("handle", false):
			var handle := float(data.get("handle", 100.0))
			state.append("broken handle" if handle <= 0.0 else ("loose handle" if handle < LOOSE_BELOW else "firm handle"))
		text += " (%s)" % " · ".join(state)
	return text


## A phone: "working · battery 99% · no signal · 14:35" when on, "turned off" when off,
## and the empty battery once the player has tried to turn it on.
func phone_state(s: Dictionary) -> String:
	if s.data.get("on", true):
		var m := int(fmod(GameClock.minutes, GameClock.MINUTES_PER_DAY))
		return "working · battery %d%% · no signal · %02d:%02d" % [ceili(float(s.data.battery)), m / 60, m % 60]
	if s.data.get("tried_empty", false):
		return "turned off · battery 0%"
	return "turned off"


func _state(data: Dictionary) -> Dictionary:
	var result := {}
	for key: String in data:
		if not key.begins_with("_"):
			result[key] = data[key]
	if result.has("wet"):
		var wet = result.wet
		result.wet = (2 if wet else 0) if wet is bool else int(wet)
		if result.wet == 0:
			result.erase("wet")
	return result


func _load(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
