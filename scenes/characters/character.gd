class_name Character
extends MapObject
## A person in the world. Works through a queue of tasks that each cost game time.
## The main character is just a Character driven by taps; others will be driven by AI.

signal task_changed(text: String)
signal stats_changed
signal message(text: String)
## A message about something new in the codex; tapping it opens the entry.
signal codex_message(text: String, id: String)
## Something stopped the work and asks whether to go on (docs/design/interruptions.md).
signal interrupted(title: String, text: String)
## The question was answered, or made moot (another order, the work stopped).
signal interruption_over

## A step onto the next hex (a hex is about 200–250 m; docs/design/island.md).
const WALK_MINUTES := 4.0
## Dragging something heavy makes every step slower.
const DRAG_WALK_MULTIPLIER := 1.5
## Actions at least this long (game minutes) show a thought bubble and fast-forward real-time.
const LONG_ACTION_MINUTES := 30.0
## How high the thought bubble floats above the line between the character and its target.
const BUBBLE_LIFT := 12.0
## The need bubble: how often (game minutes), how long (real seconds), and where above the head.
const NEED_BUBBLE_EVERY := 90.0
const NEED_BUBBLE_SECONDS := 2.5
const NEED_BUBBLE_Y := -13.0
## The phone's flashlight drains the battery this many times faster.
const FLASHLIGHT_DRAIN := 6.0

var cell: Vector2i
var body := Body.new()
var inventory := Inventory.new()
## Failed fire attempts make the next one more likely.
var fire_practice := 0
## Other things that get easier with practice: {skill: tries}.
var practice := {}
var knowledge := Knowledge.new()
## The quests going on (docs/design/endings.md#quests).
var quests := Quests.new()

var _world: World
var _queue: Array[Dictionary] = []
var _task := {}
var _progress := 0.0
var _from := Vector2.ZERO
var _bubble := ActionBubble.new()
## Now and then a thought about an urgent need (thirst, hunger...) above the head.
var _need_bubble := ActionBubble.new()
var _since_need_bubble := 0.0
## Causes already asked about ("need:drink", "fire:3,4", "sunset:2"), so they ask only once.
var asked := {}
## Waiting for the answer to an interruption: the work is paused.
var _interrupted := false


func setup(world: World, start: Vector2i) -> void:
	_world = world
	cell = start
	position = world.cell_to_position(cell)


func _ready() -> void:
	super()
	_bubble.z_index = 10
	_bubble.hide()
	add_child(_bubble)
	_need_bubble.z_index = 10
	_need_bubble.show_bar = false
	_need_bubble.position = Vector2(0, NEED_BUBBLE_Y)
	_need_bubble.hide()
	add_child(_need_bubble)
	body.message.connect(message.emit)
	body.conditions_changed.connect(_check_hands)
	body.conditions_changed.connect(stats_changed.emit)
	body.died.connect(func(_cause: String) -> void: command([]))
	inventory.changed.connect(stats_changed.emit)
	inventory.changed.connect(_check_knowledge)
	knowledge.changed.connect(_on_discovery)
	Weather.changed.connect(func(_raining: bool) -> void: _check_knowledge())
	knowledge.noticed.connect(func(id: String) -> void:
		codex_message.emit("New in the codex: %s" % Data.codex.island[id].name, id))
	knowledge.story_found.connect(func(id: String) -> void:
		codex_message.emit("A story comes to mind: %s" % Data.codex.stories[id].name, id))
	GameClock.ticked.connect(_on_ticked)


func to_save() -> Dictionary:
	return {
		cell = [cell.x, cell.y],
		body = body.to_save(),
		slots = inventory.slots,
		worn = inventory.worn,
		fire_practice = fire_practice,
		practice = practice,
		knowledge = knowledge.to_save(),
		quests = quests.to_save(),
	}


func from_save(data: Dictionary) -> void:
	cell = Vector2i(data.cell[0], data.cell[1])
	position = _world.cell_to_position(cell)
	# The inventory first: loading the body checks the hands against a broken arm.
	inventory.slots = data.slots
	inventory.worn = data.worn
	inventory.blocked_hands = 0
	body.from_save(data.body)
	fire_practice = int(data.get("fire_practice", 0))
	practice = data.get("practice", {})
	knowledge.from_save(data.get("knowledge", {}))
	quests.from_save(data.get("quests", {}))
	inventory.changed.emit()


func current_task() -> Dictionary:
	return _task


## Game minutes the current task takes in total; 0 when idle.
## The action being done now ("sleep", "cook"...), or "" when walking or idle.
func current_action() -> String:
	return _task.get("id", "") if _task.get("kind") == "act" else ""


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
	_end_interruption()
	if _task.get("kind") == "act":
		_world.save_work(_task, _progress)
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
		# Doing it several times: one task per round, each checked before it starts.
		var times := int(action.get("repeat", 1))
		for i in times:
			var round := action.duplicate()
			round.round = i + 1
			_queue.append(round)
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
		if s != null and Data.wetness(s) > 0:
			return true
	return false


## The watch shows the exact time while worn.
func knows_time() -> bool:
	return inventory.is_worn("watch")


func _check_knowledge() -> void:
	if _world:
		knowledge.check(self, _world)
		quests.check(self, _world)


## Counts something done, for the quests ("opened_crate", "lit_fire"...), and checks them.
func note(counter: String) -> void:
	practice[counter] = int(practice.get(counter, 0)) + 1
	_check_knowledge()


func _on_discovery(id: String, state: Knowledge.State) -> void:
	var def := Data.discovery(id)
	match state:
		Knowledge.State.IDEA:
			codex_message.emit("New idea: %s" % def.idea, id)
		Knowledge.State.THEORY:
			codex_message.emit("Worked out how to make: %s." % def.name, id)


## A broken arm drops what that hand held, right when it happens.
func _check_hands() -> void:
	if body.blocked_hands() == inventory.blocked_hands:
		return
	var displaced := inventory.set_blocked_hands(body.blocked_hands())
	_world.drop_all(cell, displaced)
	if not displaced.is_empty():
		message.emit("You drop what you were holding: you can't hold it with a broken arm.")


func _on_ticked(minutes: float) -> void:
	if body.dead:
		return
	body.tick(minutes, _world.body_context(self))
	_drain_phone(minutes)
	_burn_torches(minutes)
	_think_of_needs(minutes)
	stats_changed.emit()
	if _interrupted:
		return
	var left := minutes
	while left > 0.0 and is_busy():
		if _task.is_empty():
			if not _start(_queue.pop_front()):
				continue
		var used := minf(left, _task.minutes - _progress)
		_progress += used
		left -= used
		if _task.kind == "walk":
			position = _from.lerp(_world.cell_to_position(_task.to), _progress / _task.minutes)
		elif _bubble.visible:
			_bubble.progress = _progress / _task.minutes
		if _task.kind == "act" and _progress < _task.minutes:
			if _world.rules.done_early(self, _task):
				_progress = _task.minutes
			else:
				var stop := _world.rules.interruption(self, _task, _progress)
				if not stop.is_empty():
					if stop.get("ask", true):
						_interrupted = true
						GameClock.hold("interrupt")
						interrupted.emit(stop.title, stop.text)
					else:
						message.emit(stop.text)
						stop_work()
					break
		if _progress >= _task.minutes:
			_finish()
	_update_busy()


## The answer to an interruption: go on with the work (and the rounds still planned).
func go_on() -> void:
	_end_interruption()


## The answer to an interruption: stop. Work that can be picked up again keeps its progress.
func stop_work() -> void:
	_end_interruption()
	if _task.get("kind") == "act":
		_world.save_work(_task, _progress)
	_task = {}
	_queue.clear()
	_bubble.hide()
	task_changed.emit("")
	_update_busy()


func is_interrupted() -> bool:
	return _interrupted


func _end_interruption() -> void:
	if not _interrupted:
		return
	_interrupted = false
	GameClock.release("interrupt")
	interruption_over.emit()


## Returns false if the task can't start (and the plan is dropped).
func _start(task: Dictionary) -> bool:
	if task.kind == "walk" and inventory.is_dragging() and not inventory.free_hands():
		_queue.clear()
		message.emit("Your hands are full: you can't drag something and carry at the same time.")
		task_changed.emit("")
		return false
	if int(task.get("repeat", 1)) > 1:
		var reason := _world.rules.can_continue(self, task)
		if not reason.is_empty():
			_queue = _queue.filter(func(t: Dictionary) -> bool: return t.get("round", 1) <= 1)
			if task.round > 1:
				message.emit("Stopped after %d of %d: %s." % [task.round - 1, task.repeat, reason])
			else:
				message.emit("Couldn't do it: %s." % reason)
			if _queue.is_empty():
				task_changed.emit("")
			return false
	_task = task
	_progress = 0.0
	_from = position
	if task.kind == "walk":
		task.minutes = _world.step_minutes(self, task.to) * body.walk_multiplier() * _world.step_cost(task.to) \
			* (DRAG_WALK_MULTIPLIER if inventory.is_dragging() else 1.0)
	else:
		_world.rules.start(self, task)
		# Work stopped before goes on from where it was.
		var done := minf(_world.take_work(task), task.minutes - 1.0)
		if done > 0.0:
			_progress = done
			message.emit("You carry on: about %d min left." % ceili(task.minutes - done))
	var target: Vector2i = task.to if task.kind == "walk" else task.get("target", cell)
	var dx := _world.cell_to_position(target).x - position.x
	if absf(dx) > 0.5:
		flip_h = dx < 0
	if task.kind == "act" and task.minutes >= LONG_ACTION_MINUTES and task.has("bubble"):
		_bubble.icon = load("res://art/placeholder/icons/%s.png" % task.bubble)
		# Halfway between the character and the hex being worked on.
		var to_target := _world.cell_to_position(target) - position
		_bubble.position = (to_target / 2.0 - Vector2(0, BUBBLE_LIFT)).round()
		_bubble.progress = _progress / task.minutes
		_bubble.show()
	var doing: String = "Walking" if task.kind == "walk" else task.get("doing", "")
	if int(task.get("repeat", 1)) > 1:
		doing += "  %d/%d" % [task.round, task.repeat]
	task_changed.emit(doing)
	return true


func _finish() -> void:
	_bubble.hide()
	var task := _task
	_task = {}
	if task.kind == "walk":
		cell = task.to
		position = _world.cell_to_position(cell)
		_world.rules.on_step(self, cell)
		_check_knowledge()
	else:
		_world.rules.finish(self, task)
		stats_changed.emit()
		note("did_" + str(task.id))
	if _queue.is_empty():
		task_changed.emit("")


## Every NEED_BUBBLE_EVERY game minutes, the most urgent need shows above the head for a
## moment (unless a work bubble is showing).
func _think_of_needs(minutes: float) -> void:
	_since_need_bubble += minutes
	if _since_need_bubble < NEED_BUBBLE_EVERY:
		return
	var need := body.urgent_need()
	if need.is_empty() or _bubble.visible:
		return
	_since_need_bubble = 0.0
	_need_bubble.icon = load("res://art/placeholder/icons/%s.png" % need)
	_need_bubble.show()
	get_tree().create_timer(NEED_BUBBLE_SECONDS).timeout.connect(_need_bubble.hide)


## Shows what stops an action as a thought above the head for a moment (an axe, branches...).
func show_problem(icon: String) -> void:
	_need_bubble.icon = load("res://art/placeholder/icons/%s.png" % icon)
	_need_bubble.show()
	get_tree().create_timer(NEED_BUBBLE_SECONDS).timeout.connect(_need_bubble.hide)


## A burning torch burns down; rain puts it out.
func _burn_torches(minutes: float) -> void:
	for entry: Dictionary in inventory.entries():
		var s: Dictionary = entry.stack
		if float(s.data.get("lit", 0.0)) <= 0.0:
			continue
		s.data.lit = float(s.data.lit) - minutes
		if Weather.raining and _world.shelter_at(cell) == null:
			s.data.lit = 0.0
			use_one(s)
			message.emit("The rain puts the torch out.")
		elif float(s.data.lit) <= 0.0:
			use_one(s)
			message.emit("The torch burns out.")
		inventory.changed.emit()


## A phone that is on uses its battery, and turns itself off when it runs out.
func _drain_phone(minutes: float) -> void:
	for entry: Dictionary in inventory.entries():
		var s: Dictionary = entry.stack
		if not s.data.has("battery") or not s.data.get("on", true):
			continue
		var per_day := float(Data.item(s.id).get("battery_per_day", 0.0))
		if s.data.get("light", false):
			per_day *= FLASHLIGHT_DRAIN
		s.data.battery = maxf(0.0, s.data.battery - per_day * minutes / GameClock.MINUTES_PER_DAY)
		if s.data.battery <= 0.0:
			s.data.on = false
			s.data.light = false
			message.emit("The phone's screen goes dark.")


func _update_busy() -> void:
	GameClock.set_busy(self, is_busy())
