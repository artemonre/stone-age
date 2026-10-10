extends Node
## Game content loaded from the data files: items, actions and conditions.

const WATER_NAMES := {
	"": "empty",
	"sealed": "sealed water",
	"stream": "stream water, untreated",
	"sea": "seawater",
	"boiled": "boiled water",
}

var items := {}
var actions := {}
var conditions := {}


func _init() -> void:
	items = _load("res://data/items.json")
	actions = _load("res://data/actions.json")
	conditions = _load("res://data/conditions.json")


func item(id: String) -> Dictionary:
	return items.get(id, {})


func action(id: String) -> Dictionary:
	return actions.get(id, {})


## A new stack of items: {id, count, data}.
func stack(id: String, count := 1, data := {}) -> Dictionary:
	return {id = id, count = count, data = data.duplicate(true)}


## Stacks merge only when they are the same item in the same state.
func stackable(a: Dictionary, b: Dictionary) -> bool:
	return a.id == b.id and a.data == b.data


func max_stack(id: String) -> int:
	return int(item(id).get("stack", 1))


## The display name of a stack, with its state: "Water bottle (boiled water)", "Clothes (wet)".
func stack_name(s: Dictionary) -> String:
	var def := item(s.id)
	var text: String = def.get("name", s.id)
	var data: Dictionary = s.get("data", {})
	if def.has("capacity"):
		text += " (%s)" % WATER_NAMES.get(data.get("water", ""), "empty")
	if data.get("wet", false):
		text += " (wet)"
	if data.has("uses"):
		text += " (%d uses)" % int(data.uses)
	if data.has("battery"):
		text += " (battery %d%%)" % int(data.battery)
	return text


func _load(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
