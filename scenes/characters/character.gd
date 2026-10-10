class_name Character
extends MapObject
## A person in the world. Works through a queue of tasks that each cost game time.
## The main character is just a Character driven by taps; others will be driven by AI.

signal task_changed(text: String)
signal stats_changed

const WALK_MINUTES := 10.0
## Actions at least this long (game minutes) show a thought bubble and fast-forward real-time.
const LONG_ACTION_MINUTES := 30.0
## How high the thought bubble floats above the line between the character and its target.
const BUBBLE_LIFT := 12.0
## Water goes from full to empty in about 3 days (the "rule of threes").
const WATER_PER_MINUTE := 100.0 / (3 * 1440.0)

var cell: Vector2i
var needs := {water = 100.0}
var inventory := {}

var _world: World
var _queue: Array[Dictionary] = []
var _task := {}
var _progress := 0.0
var _from := Vector2.ZERO
var _bubble := ActionBubble.new()


func setup(world: World, start: Vector2i) -> void:
	_world = world
	cell = start
	position = world.cell_to_position(cell)


func _ready() -> void:
	super()
	_bubble.z_index = 10
	_bubble.hide()
	add_child(_bubble)
	GameClock.ticked.connect(_on_ticked)


## Game minutes the current task takes in total; 0 when idle.
func current_task_minutes() -> float:
	return _task.get("minutes", 0.0)


func is_busy() -> bool:
	return not _task.is_empty() or not _queue.is_empty()


## The hex the character stands on once the current step is done.
func next_cell() -> Vector2i:
	return _task.to if _task.get("kind") == "walk" else cell


## Replaces planned tasks: walk along the path, then do the action (if any).
## A step already under way is finished; an action under way is abandoned.
func command(path: Array, action := {}) -> void:
	if _task.get("kind") == "act":
		_task = {}
		_bubble.hide()
	_queue.clear()
	for step in path:
		_queue.append({kind = "walk", to = step, minutes = WALK_MINUTES})
	if not action.is_empty():
		_queue.append(action)
	_update_busy()


func _on_ticked(minutes: float) -> void:
	needs.water = maxf(0.0, needs.water - WATER_PER_MINUTE * minutes)
	stats_changed.emit()
	var left := minutes
	while left > 0.0 and is_busy():
		if _task.is_empty():
			_start(_queue.pop_front())
		var used := minf(left, _task.minutes - _progress)
		_progress += used
		left -= used
		if _task.kind == "walk":
			position = _from.lerp(_world.cell_to_position(_task.to), _progress / _task.minutes)
		elif _bubble.visible:
			_bubble.progress = _progress / _task.minutes
		if _progress >= _task.minutes:
			_finish()
	_update_busy()


func _start(task: Dictionary) -> void:
	_task = task
	_progress = 0.0
	_from = position
	var target: Vector2i = task.to if task.kind == "walk" else task.get("target", cell)
	var dx := _world.cell_to_position(target).x - position.x
	if absf(dx) > 0.5:
		flip_h = dx < 0
	if task.kind == "act" and task.minutes >= LONG_ACTION_MINUTES and task.has("icon"):
		_bubble.icon = load("res://art/placeholder/icons/%s.png" % task.icon)
		# Halfway between the character and the hex being worked on.
		var to_target := _world.cell_to_position(target) - position
		_bubble.position = (to_target / 2.0 - Vector2(0, BUBBLE_LIFT)).round()
		_bubble.progress = 0.0
		_bubble.show()
	task_changed.emit("Walking" if task.kind == "walk" else task.doing)


func _finish() -> void:
	_bubble.hide()
	if _task.kind == "walk":
		cell = _task.to
		position = _world.cell_to_position(cell)
	elif _has_items(_task.get("consumes", {})):
		for item: String in _task.get("consumes", {}):
			inventory[item] -= int(_task.consumes[item])
			if inventory[item] <= 0:
				inventory.erase(item)
		for item: String in _task.get("gives", {}):
			inventory[item] = inventory.get(item, 0) + int(_task.gives[item])
		for need: String in _task.get("restores", {}):
			needs[need] = minf(100.0, needs[need] + _task.restores[need])
		if _task.get("removes_object", false):
			_world.remove_object(_task.target)
		stats_changed.emit()
	_task = {}
	if _queue.is_empty():
		task_changed.emit("")


func _has_items(items: Dictionary) -> bool:
	for item: String in items:
		if inventory.get(item, 0) < int(items[item]):
			return false
	return true


func _update_busy() -> void:
	GameClock.set_busy(self, is_busy())
