class_name Character
extends MapObject
## A person in the world. Works through a queue of tasks that each cost game time.
## The main character is just a Character driven by taps; others will be driven by AI.

signal task_changed(text: String)
signal stats_changed
signal message(text: String)

const WALK_MINUTES := 10.0
## Dragging something heavy makes every step slower.
const DRAG_WALK_MULTIPLIER := 1.5
## Actions at least this long (game minutes) show a thought bubble and fast-forward real-time.
const LONG_ACTION_MINUTES := 30.0
## How high the thought bubble floats above the line between the character and its target.
const BUBBLE_LIFT := 12.0

var cell: Vector2i
var body := Body.new()
var inventory := Inventory.new()
## Failed fire attempts make the next one more likely.
var fire_practice := 0

var _world: World
var _queue: Array[Dictionary] = []
var _task := {}
var _progress := 0.0
var _from := Vector2.ZERO
var _bubble := ActionBubble.new()
var _bubble_base := Vector2.ZERO
## The sprite's anchor without any height, and how far up it is drawn right now
## (raised hexes, rising and falling smoothly on slopes).
var _anchor := Vector2.ZERO
var _lift := 0.0


func setup(world: World, start: Vector2i) -> void:
	_world = world
	cell = start
	position = world.cell_to_position(cell)
	_anchor = -offset - Vector2(0, world.height_px(start))
	_set_lift(world.height_px(start))


func _ready() -> void:
	super()
	_bubble.z_index = 10
	_bubble.hide()
	add_child(_bubble)
	body.message.connect(message.emit)
	body.conditions_changed.connect(stats_changed.emit)
	body.died.connect(func(_cause: String) -> void: command([]))
	inventory.changed.connect(stats_changed.emit)
	GameClock.ticked.connect(_on_ticked)


func to_save() -> Dictionary:
	return {
		cell = [cell.x, cell.y],
		body = body.to_save(),
		slots = inventory.slots,
		worn = inventory.worn,
		fire_practice = fire_practice,
	}


func from_save(data: Dictionary) -> void:
	cell = Vector2i(data.cell[0], data.cell[1])
	position = _world.cell_to_position(cell)
	_set_lift(_world.height_px(cell))
	body.from_save(data.body)
	inventory.slots = data.slots
	inventory.worn = data.worn
	inventory.blocked_hands = body.blocked_hands()
	fire_practice = int(data.get("fire_practice", 0))
	inventory.changed.emit()


func current_task() -> Dictionary:
	return _task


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
	if body.dead:
		_task = {}
		_bubble.hide()
		_update_busy()
		return
	for step in path:
		_queue.append({kind = "walk", to = step, minutes = WALK_MINUTES})
	if not action.is_empty():
		_queue.append(action)
	_update_busy()


## True if this exact stack is still carried.
func owns(stack: Dictionary) -> bool:
	for entry: Dictionary in inventory.entries():
		if is_same(entry.stack, stack):
			return true
	return false


## Uses up one item from a carried stack.
func use_one(stack: Dictionary) -> void:
	for entry: Dictionary in inventory.entries():
		if is_same(entry.stack, stack):
			stack.count -= 1
			if stack.count <= 0:
				inventory.remove_at(entry.row, entry.index)
			inventory.normalize()
			inventory.changed.emit()
			return


func worn_stacks() -> Array:
	return inventory.worn.values().filter(func(s: Variant) -> bool: return s != null)


## What rain can reach: worn clothes and things held in the hands (pockets stay dry).
func worn_and_hand_stacks() -> Array:
	var result := worn_stacks()
	for s in inventory.slots.hands:
		if s is Dictionary:
			result.append(s)
	return result


func wears_wet_clothes() -> bool:
	for slot in ["body", "legs"]:
		var s = inventory.worn.get(slot)
		if s != null and s.data.get("wet", false):
			return true
	return false


## The watch shows the exact time while worn.
func knows_time() -> bool:
	return inventory.is_worn("watch")


func _on_ticked(minutes: float) -> void:
	if body.dead:
		return
	body.tick(minutes, _world.body_context(self))
	_drain_phone(minutes)
	if body.blocked_hands() != inventory.blocked_hands:
		var displaced := inventory.set_blocked_hands(body.blocked_hands())
		_world.drop_all(cell, displaced)
		if not displaced.is_empty():
			message.emit("You can't hold that with a broken arm.")
	stats_changed.emit()
	var left := minutes
	while left > 0.0 and is_busy():
		if _task.is_empty():
			if not _start(_queue.pop_front()):
				continue
		var used := minf(left, _task.minutes - _progress)
		_progress += used
		left -= used
		if _task.kind == "walk":
			var t: float = _progress / _task.minutes
			position = _from.lerp(_world.cell_to_position(_task.to), t)
			_set_lift(lerpf(_world.height_px(cell), _world.height_px(_task.to), t))
		elif _bubble.visible:
			_bubble.progress = _progress / _task.minutes
		if _progress >= _task.minutes:
			_finish()
	_update_busy()


## Returns false if the task can't start (and the plan is dropped).
func _start(task: Dictionary) -> bool:
	if task.kind == "walk" and inventory.is_dragging() and not inventory.free_hands():
		_queue.clear()
		message.emit("Your hands are full: you can't drag something and carry at the same time.")
		task_changed.emit("")
		return false
	_task = task
	_progress = 0.0
	_from = position
	if task.kind == "walk":
		task.minutes = WALK_MINUTES * body.walk_multiplier() \
			* (DRAG_WALK_MULTIPLIER if inventory.is_dragging() else 1.0)
	else:
		_world.rules.start(self, task)
	var target: Vector2i = task.to if task.kind == "walk" else task.get("target", cell)
	var dx := _world.cell_to_position(target).x - position.x
	if absf(dx) > 0.5:
		flip_h = dx < 0
	if task.kind == "act" and task.minutes >= LONG_ACTION_MINUTES and task.has("bubble"):
		_bubble.icon = load("res://art/placeholder/icons/%s.png" % task.bubble)
		# Halfway between the character and the hex being worked on.
		var to_target := _world.surface_position(target) - _world.surface_position(cell)
		_bubble_base = (to_target / 2.0 - Vector2(0, BUBBLE_LIFT)).round()
		_set_lift(_lift)
		_bubble.progress = 0.0
		_bubble.show()
	task_changed.emit("Walking" if task.kind == "walk" else task.get("doing", ""))
	return true


func _finish() -> void:
	_bubble.hide()
	var task := _task
	_task = {}
	if task.kind == "walk":
		cell = task.to
		position = _world.cell_to_position(cell)
		_set_lift(_world.height_px(cell))
	else:
		_world.rules.finish(self, task)
	if _queue.is_empty():
		task_changed.emit("")


func _set_lift(px: float) -> void:
	_lift = px
	offset = -_anchor - Vector2(0, roundf(px))
	_bubble.position = _bubble_base - Vector2(0, roundf(px))


func _drain_phone(minutes: float) -> void:
	for entry: Dictionary in inventory.entries():
		var s: Dictionary = entry.stack
		if s.data.has("battery") and s.data.battery > 0:
			var per_day := float(Data.item(s.id).get("battery_per_day", 0.0))
			s.data.battery = maxf(0.0, s.data.battery - per_day * minutes / GameClock.MINUTES_PER_DAY)


func _update_busy() -> void:
	GameClock.set_busy(self, is_busy())
