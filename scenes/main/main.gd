extends Node2D
## Root scene: puts the world, the camera and the HUD together, and turns
## taps, drags and pinches into camera moves and commands for the main character.

## The camera zoom is the pixel scale, so it stays a whole number.
const MIN_ZOOM := 2
const MAX_ZOOM := 10
## Hexes across the screen at the default zoom.
const DEFAULT_HEXES_ACROSS := 8
const HEX_STEP_X := 24 # horizontal distance between hex columns, in art pixels
## How far (in screen pixels) a press may move and still count as a tap.
const TAP_SLOP := 24.0
## How much the finger distance must change for a pinch to zoom.
const PINCH_STEP := 1.25
## Zoom levels changed by one pinch (or one mouse-wheel notch).
const ZOOM_STEP := 2
## Menu option for walking onto a hex that also offers actions (a pile, a fireplace).
const WALK_HERE := "walk_here"
## Autosave once per game hour and whenever the app is left.
const AUTOSAVE_MINUTES := 60.0
## Holding a finger this long (seconds) is a long press: the hex's menu, with Observe.
const LONG_PRESS := 0.45
## Paths go only over hexes the character has seen.
const NO_KNOWN_WAY := "You don't know a way there."

var _zoom := 4
var _pressed := false
var _dragging := false
var _press_position := Vector2.ZERO
## Fingers currently down, by touch index.
var _touches := {}
## True once a second finger joined the current gesture: no tap and no pan until all lift.
var _multi_touch := false
var _pinch_start := 0.0
var _pinch_done := false
var _since_save := 0.0
var _press_time := 0
## The long press already opened the menu during this press: releasing does nothing more.
var _long_fired := false
## The marked hex (the last one tapped) and its main action right now ("" when none): a tap on
## it while it shows the action's icon does the action (docs/design/ui.md, step 4).
var _marked := Vector2i.ZERO
var _has_mark := false
var _mark_action := ""
## Walking into the fog, one step at a time (docs/design/ui.md, step 5): {goal, start, walked,
## next}; empty when not.
var _fog_walk := {}
## The zoom a new game starts with (about DEFAULT_HEXES_ACROSS hexes across).
var _default_zoom := 4
## Placing a building: its action id, the hex the blueprint is on, and the view to go back to.
var _build_id := ""
var _build_cell := Vector2i.ZERO
var _view_before := {}

@onready var _world: World = $World
@onready var _camera: Camera2D = $Camera
@onready var _hud: Hud = $HUD


func _ready() -> void:
	var width := get_viewport_rect().size.x
	_default_zoom = int(width / (DEFAULT_HEXES_ACROSS * HEX_STEP_X + 8))
	_set_zoom(_default_zoom)
	_camera.position = _world.player.position
	_clamp_camera()
	_hud.setup(_world.player, _world)
	_hud.task_requested.connect(func(task: Dictionary) -> void:
		_fog_walk = {}
		_world.player.command([], task))
	# Opening a storage or a pile: the storage window.
	_world.window_requested.connect(func(cell: Vector2i) -> void: _hud.open_window("storage", cell))
	_world.observed.connect(func(title: String, text: String) -> void: _hud.show_event(title, text))
	_world.messages_requested.connect(func() -> void:
		_hud.show_cards("Messages", "No signal", Data.story.messages))
	var quests := _world.player.quests
	quests.started.connect(func(quest: String) -> void:
		var intro: Dictionary = Data.quests[quest].get("intro", {})
		if not intro.is_empty():
			_hud.show_event(intro.title, intro.text))
	quests.step_opened.connect(func(quest: String, step: String) -> void:
		# Short in the log; the thought and the hint are in the Quests tab (a tap opens it).
		_hud.show_message("New: %s." % _quest_step(quest, step).name, "quests"))
	quests.step_done.connect(func(quest: String, step: String) -> void:
		_hud.show_message("Done: %s." % _quest_step(quest, step).name, "quests"))
	quests.finished.connect(func(quest: String) -> void:
		if quest == "tutorial":
			Prefs.set_value("tutorial_seen", true)
		_hud.show_message("Done: %s." % Data.quests[quest].name, "quests"))
	if _world.new_game:
		_hud.show_story(Data.story.intro, func() -> void: _start_quests())
	elif quests.active.is_empty() and quests.done.is_empty():
		# A game saved before the quests: they start now.
		_start_quests.call_deferred()
	_hud.wait_pressed.connect(_on_wait_pressed)
	_hud.restart_pressed.connect(restart)
	_hud.action_chosen.connect(_on_action_chosen)
	_hud.build_requested.connect(_start_building)
	_hud.build_confirmed.connect(_confirm_building)
	_hud.build_cancelled.connect(_stop_building)
	_hud.menu_closed.connect(func() -> void:
		GameClock.release("menu")
		_refresh_mark())
	GameClock.ticked.connect(func(_minutes: float) -> void: _refresh_mark())
	_world.player.task_changed.connect(_on_player_task_changed)
	var player := _world.player
	player.interrupted.connect(func(title: String, text: String) -> void:
		_hud.ask_to_go_on(title, text, player.go_on, func() -> void:
			_fog_walk = {}
			player.stop_work()))
	player.interruption_over.connect(_hud.end_question)
	_world.reef_covered_under_player.connect(_on_reef_covered)
	_world.player.body.died.connect(_on_player_died)
	_world.plane_heard.connect(_on_plane_heard)
	_world.plane_gone.connect(func() -> void: _hud.show_message("The drone fades away."))
	_world.rescued.connect(func() -> void: end_game("rescue"))
	_world.sailed.connect(func(ending: String) -> void: end_game(ending))
	_world.debug_tools["Plane now"] = func() -> void: _world.plane.pass_now()
	_world.debug_tools["Turn the wind"] = func() -> void: Weather.set_offshore(not Weather.offshore)
	GameClock.ticked.connect(_autosave_tick)



func _autosave_tick(minutes: float) -> void:
	_since_save += minutes
	if _since_save >= AUTOSAVE_MINUTES:
		_since_save = 0.0
		save()


## The quests that start with a new game. The tutorial only until it has been finished once
## (docs/design/tutorial.md#only-on-the-first-playthrough); without it, the quests that follow
## it start at once (for now: when the raft quest starts then is still open).
func _start_quests() -> void:
	var player := _world.player
	var skip_tutorial := bool(Prefs.get_value("tutorial_seen", false))
	for quest: String in Data.quests:
		if Data.quests[quest].get("start", "") != "new_game":
			continue
		if quest == "tutorial" and skip_tutorial:
			for next: String in Data.quests:
				if Data.quests[next].get("start", "") == "after:tutorial":
					player.quests.start(next)
			continue
		player.quests.start(quest)
	player.quests.check(player, _world)


func _quest_step(quest: String, step: String) -> Dictionary:
	for s: Dictionary in Data.quests[quest].steps:
		if s.id == step:
			return s
	return {}


## The game has ended (an end screen): nothing is saved any more.
var _ended := false


func save() -> void:
	if not _world.player.body.dead and not _ended:
		SaveGame.write(_world.save_state())


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			if _world:
				save()


## A distant engine: the work stops, and a card says only what is heard (and, by the sea, seen).
func _on_plane_heard() -> void:
	var player := _world.player
	if player.body.dead or _ended:
		return
	_fog_walk = {}
	player.stop_work()
	var text := "A faint hum from far away, rising and falling."
	if _world.by_the_sea(player.cell):
		text += " Far out over the sea, a tiny dot crawls across the sky."
	_hud.show_event("A distant drone… an engine?", text)


func _on_player_died(cause: String) -> void:
	end_game("death", cause)


## The end of the game (docs/design/endings.md#the-end-screens): the ending's pages, then the
## end screen with the days and a few numbers. The saved game is gone.
func end_game(ending: String, cause := "") -> void:
	_ended = true
	SaveGame.delete()
	var e: Dictionary = Data.story.endings[ending]
	var pages: Array = []
	for page: String in e.pages:
		pages.append(page.replace("{cause}", e.get("causes", {}).get(cause, "It was too much, in the end.")))
	var player := _world.player
	var made := Data.discoveries.keys().filter(func(id: String) -> bool:
		return player.knowledge.state(id) == Knowledge.State.MADE).size()
	var numbers := [
		["Discoveries made", "%d of %d" % [made, Data.discoveries.size()]],
		["Fish caught", str(int(player.practice.get("fishing_hits", 0)))],
		["Island explored", "%d%%" % roundi(_world.explored_share() * 100.0)],
	]
	_hud.show_ending(pages, e.title, GameClock.day(), numbers, restart)


## A new game from the start of the map.
func restart() -> void:
	SaveGame.delete()
	GameClock.reset()
	Weather.reset()
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if not _build_id.is_empty():
		_building_input(event)
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_finger_drag(event)
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion and _pressed and not _multi_touch:
		if not _dragging and event.position.distance_to(_press_position) > TAP_SLOP:
			_dragging = true
			_close_action_menu()
			_note_once("moved_camera")
		if _dragging:
			_camera.position -= event.relative / _camera.zoom
			_clamp_camera()


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() == 2:
			_multi_touch = true
			_pinch_start = _finger_distance()
			_pinch_done = false
	else:
		_touches.erase(event.index)
		if _touches.is_empty():
			_multi_touch = false


## One pinch zooms at most once, however far the fingers move.
func _on_finger_drag(event: InputEventScreenDrag) -> void:
	_touches[event.index] = event.position
	if _touches.size() != 2 or _pinch_done or _pinch_start <= 0.0:
		return
	var ratio := _finger_distance() / _pinch_start
	if ratio > PINCH_STEP:
		_set_zoom(_zoom + ZOOM_STEP)
		_pinch_done = true
		_note_once("zoomed")
	elif ratio < 1.0 / PINCH_STEP:
		_set_zoom(_zoom - ZOOM_STEP)
		_pinch_done = true
		_note_once("zoomed")


func _on_mouse_button(event: InputEventMouseButton) -> void:
	if not event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom + ZOOM_STEP)
			_note_once("zoomed")
		MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom - ZOOM_STEP)
			_note_once("zoomed")
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressed = true
				_dragging = false
				_press_position = event.position
				_press_time = Time.get_ticks_msec()
				_long_fired = false
			elif _pressed:
				_pressed = false
				if _dragging or _multi_touch or _long_fired:
					return
				_tap(event.position)


## A count for the tutorial, the first time only (moving the map, zooming, menus).
func _note_once(counter: String) -> void:
	var player := _world.player
	if player and not player.practice.has(counter):
		player.note(counter)


## The hex the current quest step is about: a ring on it, an arrow at the edge when it is
## off-screen. The hex is picked once per step (or part) and kept while it still fits.
func _update_quest_marker() -> void:
	var player := _world.player
	var h := player.quests.current_highlight()
	if h.is_empty() or _ended:
		_world.hide_quest_marker()
		_hud.quest_arrow.hide()
		return
	var saved: Variant = player.quests.targets.get(h.key)
	var cell := Vector2i(-9999, -9999)
	if saved != null:
		cell = Vector2i(int(saved[0]), int(saved[1]))
		if h.spec != "walk" and not _fits(h.spec, cell):
			cell = Vector2i(-9999, -9999)
	if cell.x == -9999:
		cell = _find_target(h.spec)
		if cell.x == -9999:
			_world.hide_quest_marker()
			_hud.quest_arrow.hide()
			return
		player.quests.targets[h.key] = [cell.x, cell.y]
	_world.show_quest_marker(cell)
	_hud.quest_arrow.point_to(get_viewport().get_canvas_transform() * _world.cell_to_position(cell))


## A hex for a highlight: "walk" (3–4 steps away, on land), "object:<type>", "terrain:<a|b>",
## "crabs", "fire".
func _find_target(spec: String) -> Vector2i:
	var player := _world.player
	if spec == "walk":
		var from := player.cell
		return _world.nearest_cell(from, func(c: Vector2i) -> bool:
			var d := _world.hex_distance(from, c)
			if d < 3 or d > 4 or not _world.is_passable(c) or _world.terrain_at(c) in ["shallow", "reef"]:
				return false
			var path := _world.find_path(from, c)
			return not path.is_empty() and path.size() <= 6)
	return _world.nearest_cell(player.cell, func(c: Vector2i) -> bool: return _fits(spec, c))


func _fits(spec: String, cell: Vector2i) -> bool:
	var obj := _world.object_at(cell)
	if spec.begins_with("object:"):
		return obj != null and obj.type == spec.substr(7)
	if spec.begins_with("terrain:"):
		return obj == null and _world.terrain_at(cell) in spec.substr(8).split("|")
	match spec:
		"crabs":
			return _world.resource_max(cell, "crabs") > 0
		"fire":
			return obj != null and obj.type == "fireplace"
	return false


## A long press opens the hex's menu as soon as the finger has been held long enough.
func _process(_delta: float) -> void:
	_update_quest_marker()
	if not _build_id.is_empty():
		return
	if _pressed and not _dragging and not _multi_touch and not _long_fired 			and Time.get_ticks_msec() - _press_time >= LONG_PRESS * 1000.0:
		_long_fired = true
		_tap(_press_position, true)


func _finger_distance() -> float:
	var points := _touches.values()
	return (points[0] as Vector2).distance_to(points[1])


## A tap walks towards the hex and marks it; a tap on the marked hex while it shows its main
## action's icon does that action. Tapping the character's own hex marks it, or opens its menu
## when it has no main action. A long press always opens the full menu, Observe at its end
## (docs/design/ui.md, step 4).
func _tap(screen_position: Vector2, long_press := false) -> void:
	if _hud.is_menu_open():
		_close_action_menu()
		_hud.close_settings()
		return
	var world_position := get_viewport().get_canvas_transform().affine_inverse() * screen_position
	var cell := _world.position_to_cell(world_position)
	_hud.show_hex(cell)
	var player := _world.player
	var own := cell == player.next_cell()
	_fog_walk = {}
	if long_press:
		_note_once("full_menu")
		if own:
			_note_once("self_menu")
		# Out of sight nothing is known for sure about a hex: what it was, and Walk.
		if not own and not _world.in_sight(cell):
			var walk: Array[String] = [WALK_HERE]
			_show_action_menu(cell, walk, _world.describe(cell, false))
			return
		var actions := _world.rules.cell_actions(cell)
		if own:
			var all := _world.rules.self_actions(player)
			all.append_array(actions)
			_show_action_menu(cell, all, "You")
			return
		if _world.is_passable(cell):
			actions.push_front(WALK_HERE)
		_show_action_menu(cell, actions, _world.describe(cell))
		return
	# The icon decides: a tap on the marked hex showing a main action does it.
	if _has_mark and cell == _marked:
		_refresh_mark()
		if not _mark_action.is_empty():
			_do_main(_mark_action, cell)
			return
	if own:
		_mark(cell)
		if _mark_action.is_empty():
			var all := _world.rules.self_actions(player)
			all.append_array(_world.rules.cell_actions(cell))
			_note_once("self_menu")
			_show_action_menu(cell, _without_observe(all), "You")
		return
	# Any other hex: walk onto it, or as close as possible to one that can't be walked onto; into
	# the fog step by step.
	_mark(cell)
	if not _world.is_seen(cell):
		_walk_into_fog(cell)
		return
	var plan := _world.plan_walk_near(player, cell)
	if plan.is_empty():
		_hud.show_message(NO_KNOWN_WAY)
		return
	if not plan.path.is_empty():
		player.command(plan.path)


## The tide covered the reef under the character: swim to the nearest land, or stay. A walk
## already under way just goes on, swimming.
func _on_reef_covered() -> void:
	var player := _world.player
	if player.current_task().get("kind") == "walk":
		return
	player.stop_work()
	_fog_walk = {}
	GameClock.hold("tide")
	_hud.ask_to_go_on("The sea covers the reef",
		"The tide has come in: the water is up to your chest. You can swim back, slowly, but you'll get soaked.",
		func() -> void:
			GameClock.release("tide")
			var plan := _world.plan_swim_out(player)
			if plan.is_empty():
				_hud.show_message(NO_KNOWN_WAY)
			else:
				_mark(plan.path[-1])
				player.command(plan.path),
		func() -> void: GameClock.release("tide"),
		["Swim to land", "Stay"])


## Walking into the fog: each step is chosen when the one before ends, with what is in sight then.
func _walk_into_fog(goal: Vector2i) -> void:
	var from := _world.player.next_cell()
	_fog_walk = {goal = goal, start = from, walked = {from: true}}
	_fog_step()


func _fog_step() -> void:
	var player := _world.player
	var step := _world.fog_step(player.next_cell(), _fog_walk.goal, _fog_walk.start, _fog_walk.walked)
	if step.has("cell"):
		_fog_walk.walked[step.cell] = true
		_fog_walk.next = step.cell
		var path: Array[Vector2i] = [step.cell]
		player.command(path)
		return
	if step.stop == "blocked":
		player.show_problem("sneakers")
		_hud.show_message("The way is blocked.")
	_fog_walk = {}


## Marks a hex: the marker on it, and its main action's icon.
func _mark(cell: Vector2i) -> void:
	_marked = cell
	_has_mark = true
	_refresh_mark()


## The marked hex's main action changes with the situation (a fire lit, food at hand...). Only
## hexes in sight have one: nothing is known for sure about the others. The marker shows while
## there is an icon, the character is busy (going there, working) or the hex's menu is open.
func _refresh_mark() -> void:
	_mark_action = ""
	if not _has_mark or not _build_id.is_empty():
		return
	var player := _world.player
	if _world.in_sight(_marked):
		_mark_action = _world.rules.main_action(player, _marked)
	if _mark_action.is_empty():
		_world.hide_main_icon()
	else:
		var def := Data.action(_mark_action.get_slice(":", 0))
		_world.show_main_icon(_marked, str(def.get("bubble", def.get("icon", "hand"))))
	if not _mark_action.is_empty() or player.is_busy() or _hud.is_menu_open():
		_world.show_marker(_marked)
	else:
		_world.hide_marker()


func _without_observe(actions: Array[String]) -> Array[String]:
	return actions.filter(func(id: String) -> bool: return id != "observe")


## A hex's main action: done if it can be, otherwise the character thinks of what is missing
## and the log says it.
func _do_main(act: String, cell: Vector2i) -> void:
	var player := _world.player
	var id := act.get_slice(":", 0)
	var food := act.get_slice(":", 1) if act.contains(":") else ""
	var needs := _world.rules.requirements(player, id, cell, food)
	for need: Dictionary in needs:
		if not need.ok:
			player.show_problem(ActionRules.problem_icon(id, needs))
			_hud.show_message("Can't %s: %s." % [str(Data.action(id).label).to_lower(), need.why])
			return
	_on_action_chosen(act, cell, 1)


func _show_action_menu(cell: Vector2i, actions: Array[String], title: String) -> void:
	var options := []
	for id in actions:
		if id == WALK_HERE:
			options.append({id = id, label = "Walk", tool = "sneakers", enabled = true, reason = ""})
		elif not Data.action(id).get("menu", true):
			# Done from elsewhere (the pile's storage view).
			continue
		elif id == "cook":
			options.append_array(_cook_options(cell))
		else:
			options.append(_action_option(id, cell))
	options = _grouped(options)
	GameClock.hold("menu")
	_mark(cell)
	# Screen points just above the object on the hex and just below the hex.
	var canvas := get_viewport().get_canvas_transform()
	var center := _world.cell_to_position(cell)
	var above := canvas * (center - Vector2(0, _world.object_height(cell)))
	var below := canvas * (center + Vector2(0, 11))
	_hud.show_actions(title, options, cell, above, below)


## One action in the menu: its name (and its name inside a category, with what is at hand),
## what it needs, and how many times it can be done.
func _action_option(id: String, cell: Vector2i, food := "") -> Dictionary:
	var rules := _world.rules
	var def := Data.action(id)
	var needs := rules.requirements(_world.player, id, cell, food)
	var enabled := not needs.any(func(n: Dictionary) -> bool: return not n.ok)
	var times := rules.max_repeat(_world.player, id, cell) if enabled and food.is_empty() else 1
	var option_label: String = def.get("option", def.label)
	var count := rules.shown_count(_world.player, id, cell)
	if count >= 0:
		option_label += " (%d)" % count
	return {id = id, label = def.label, option_label = option_label, tool = def.get("icon", "hand"), enabled = enabled, needs = needs,
		repeat = times, repeat_start = rules.repeat_start(_world.player, id, times), repeat_yield = rules.repeat_yield(id)}


## Cooking: one option per kind of raw food at hand ("Fish (2)"); just "Cook" if there is none.
func _cook_options(cell: Vector2i) -> Array:
	var foods := _world.rules.raw_foods(_world.player, cell)
	if foods.is_empty():
		return [_action_option("cook", cell)]
	var result := []
	for food: String in foods:
		var name: String = Data.item(food).name.trim_prefix("Raw ")
		var option := _action_option("cook", cell, food)
		option.id = "cook:" + food
		option.label = "Cook %s" % name.to_lower()
		option.option_label = "%s (%d)" % [name.capitalize(), foods[food]]
		option.tool = Data.item(food).get("icon", option.tool)
		result.append(option)
	return result


## Actions of one category become one button that opens them (data/menus.json), when there are
## two or more of them; a lone one stays a plain button. Order: where the first of them was.
func _grouped(options: Array) -> Array:
	var members := {}
	for option: Dictionary in options:
		var group := Data.group_of(option.id.get_slice(":", 0))
		if not group.is_empty():
			if not members.has(group):
				members[group] = []
			members[group].append(option)
	# Inside a category, its actions come in the order data/menus.json lists them.
	for group: String in members:
		var order: Array = Data.menu_groups[group].actions
		members[group].sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return order.find(a.id.get_slice(":", 0)) < order.find(b.id.get_slice(":", 0)))
	var result := []
	var placed := {}
	for option: Dictionary in options:
		var group := Data.group_of(option.id.get_slice(":", 0))
		if group.is_empty() or members[group].size() < 2:
			result.append(option)
		elif not placed.has(group):
			placed[group] = true
			var def: Dictionary = Data.menu_groups[group]
			result.append({id = "group:" + group, label = def.label, tool = def.icon, enabled = true, options = members[group]})
	return result


func _on_action_chosen(id: String, cell: Vector2i, times: int) -> void:
	GameClock.release("menu")
	_fog_walk = {}
	if id == WALK_HERE and not _world.is_seen(cell):
		_mark(cell)
		_walk_into_fog(cell)
		return
	# "cook:raw_fish": an action and what it is done with.
	var food := id.get_slice(":", 1) if id.contains(":") else ""
	id = id.get_slice(":", 0)
	var plan := _world.plan_walk_near(_world.player, cell) if id == WALK_HERE else _world.plan_action(_world.player, cell, id)
	if not food.is_empty() and plan.has("action"):
		plan.action.food = food
	if times > 1 and plan.has("action"):
		plan.action.repeat = times
	if plan.is_empty():
		_hud.show_message(NO_KNOWN_WAY)
		return
	_mark(cell)
	# Already as close as it gets: nothing to do.
	if plan.path.is_empty() and not plan.has("action"):
		return
	_world.player.command(plan.path, plan.get("action", {}))


# --- Placing a building (docs/design/ui.md) -------------------------------------

## The map stays where it was, at the default zoom; the blueprint starts on the character's hex
## and moves to any hex tapped.
func _start_building(id: String) -> void:
	_build_id = id
	_view_before = {zoom = _zoom, position = _camera.position}
	_set_zoom(_default_zoom)
	_pressed = false
	GameClock.hold("build")
	_world.hide_main_icon()
	_hud.show_build_mode(id)
	_move_blueprint(_world.player.next_cell())


func _move_blueprint(cell: Vector2i) -> void:
	_build_cell = cell
	var needs := _world.rules.requirements(_world.player, _build_id, cell)
	var ok := not needs.any(func(n: Dictionary) -> bool: return not n.ok)
	_world.show_blueprint(Data.action(_build_id).builds, cell, ok)
	_hud.update_build_mode(needs)


## Only taps count while placing: no panning, zooming or menus.
func _building_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		_pressed = true
		_press_position = event.position
	elif _pressed:
		_pressed = false
		if event.position.distance_to(_press_position) <= TAP_SLOP:
			var world_position: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			_move_blueprint(_world.position_to_cell(world_position))


func _confirm_building() -> void:
	var plan := _world.plan_action(_world.player, _build_cell, _build_id)
	var cell := _build_cell
	_stop_building()
	if plan.is_empty():
		_hud.show_message("Can't get there")
		return
	_mark(cell)
	_world.player.command(plan.path, plan.action)


func _stop_building() -> void:
	_build_id = ""
	_world.hide_blueprint()
	_hud.hide_build_mode()
	GameClock.release("build")
	if not _view_before.is_empty():
		_set_zoom(_view_before.zoom)
		_camera.position = _view_before.position
		_clamp_camera()
	_refresh_mark()


func _on_wait_pressed() -> void:
	var player := _world.player
	player.command([], _world.rules.make_task("wait", player.next_cell()))


func _on_player_task_changed(text: String) -> void:
	GameClock.action_minutes = _world.player.current_task_minutes()
	GameClock.walking = _world.player.current_task().get("kind") == "walk"
	_refresh_mark()
	# A step into the fog done: the next one.
	var player := _world.player
	if not _fog_walk.is_empty() and text.is_empty() and not player.is_busy() and player.cell == _fog_walk.get("next"):
		_fog_step.call_deferred()


## The menu sits next to its hex on screen, so it closes when the view moves.
func _close_action_menu() -> void:
	if _hud.is_action_menu_open():
		_hud.hide_actions()


func _set_zoom(zoom: int) -> void:
	_close_action_menu()
	_zoom = clampi(zoom, MIN_ZOOM, MAX_ZOOM)
	_camera.zoom = Vector2(_zoom, _zoom)
	_clamp_camera()


func _clamp_camera() -> void:
	var rect := _world.get_map_rect()
	_camera.position = _camera.position.clamp(rect.position, rect.end)
