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
## A second tap this soon (seconds) after the first, near it, is a double tap.
const DOUBLE_TAP := 0.25
## A hex menu from a single tap opens this much later (seconds), so a quick double tap doesn't
## flash it; the hex is marked at once so the tap shows it was felt.
const MENU_DELAY := 0.15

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
## This press is the second tap of a double tap: releasing it walks there.
var _double := false
## When and where the last single tap ended (ms; -1 when the next tap can't make a double).
var _last_tap_time := -1
var _last_tap_position := Vector2.ZERO
## A tap waiting for the double-tap time to pass: a menu {cell, actions, title, at} or the main
## action {cell, act, at}.
var _pending_menu := {}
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
	_hud.task_requested.connect(func(task: Dictionary) -> void: _world.player.command([], task))
	# Opening a storage or a pile: the storage window.
	_world.window_requested.connect(func(cell: Vector2i) -> void: _hud.open_window("storage", cell))
	_world.observed.connect(func(title: String, text: String) -> void: _hud.show_event(title, text))
	_hud.wait_pressed.connect(_on_wait_pressed)
	_hud.action_chosen.connect(_on_action_chosen)
	_hud.build_requested.connect(_start_building)
	_hud.build_confirmed.connect(_confirm_building)
	_hud.build_cancelled.connect(_stop_building)
	_hud.menu_closed.connect(func() -> void:
		GameClock.release("menu")
		if not _world.player.is_busy():
			_world.hide_marker())
	_world.player.task_changed.connect(_on_player_task_changed)
	var player := _world.player
	player.interrupted.connect(func(title: String, text: String) -> void:
		_hud.ask_to_go_on(title, text, player.go_on, player.stop_work))
	player.interruption_over.connect(_hud.end_question)
	_world.player.body.died.connect(_on_player_died)
	GameClock.ticked.connect(_autosave_tick)



func _autosave_tick(minutes: float) -> void:
	_since_save += minutes
	if _since_save >= AUTOSAVE_MINUTES:
		_since_save = 0.0
		save()


func save() -> void:
	if not _world.player.body.dead:
		SaveGame.write(_world.save_state())


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			if _world:
				save()


func _on_player_died(cause: String) -> void:
	SaveGame.delete()
	_hud.show_event("You died", "You died of %s on day %d." % [cause, GameClock.day()], "Start again", restart)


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
			_cancel_pending_menu()
			_close_action_menu()
		if _dragging:
			_camera.position -= event.relative / _camera.zoom
			_clamp_camera()


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() == 2:
			_multi_touch = true
			_cancel_pending_menu()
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
	elif ratio < 1.0 / PINCH_STEP:
		_set_zoom(_zoom - ZOOM_STEP)
		_pinch_done = true


func _on_mouse_button(event: InputEventMouseButton) -> void:
	if not event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom + ZOOM_STEP)
		MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom - ZOOM_STEP)
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressed = true
				_dragging = false
				_press_position = event.position
				_press_time = Time.get_ticks_msec()
				_long_fired = false
				var since := Time.get_ticks_msec() - _last_tap_time
				if _last_tap_time >= 0 and since <= DOUBLE_TAP * 1000.0 \
						and event.position.distance_to(_last_tap_position) <= 2.0 * TAP_SLOP:
					_double = true
					_cancel_pending_menu()
			elif _pressed:
				_pressed = false
				var double := _double
				_double = false
				_last_tap_time = -1
				if _dragging or _multi_touch or _long_fired:
					return
				if double:
					_walk_to(event.position)
				else:
					_last_tap_time = Time.get_ticks_msec()
					_last_tap_position = event.position
					_tap(event.position)


## A long press opens the hex's menu as soon as the finger has been held long enough.
func _process(_delta: float) -> void:
	if not _build_id.is_empty():
		return
	if not _pending_menu.is_empty() and Time.get_ticks_msec() - int(_pending_menu.at) >= MENU_DELAY * 1000.0:
		var menu := _pending_menu
		_pending_menu = {}
		if menu.has("act"):
			_do_main(menu.act, menu.cell)
		else:
			_show_action_menu(menu.cell, menu.actions, menu.title)
	if _pressed and not _dragging and not _multi_touch and not _long_fired 			and Time.get_ticks_msec() - _press_time >= LONG_PRESS * 1000.0:
		_long_fired = true
		_tap(_press_position, true)


func _finger_distance() -> float:
	var points := _touches.values()
	return (points[0] as Vector2).distance_to(points[1])


## A tap walks to a plain hex or opens the menu of a hex with actions; a long press always
## opens the menu (Observe is in every hex's menu).
func _tap(screen_position: Vector2, long_press := false) -> void:
	if _hud.is_menu_open():
		_close_action_menu()
		_hud.close_settings()
		return
	var world_position := get_viewport().get_canvas_transform().affine_inverse() * screen_position
	var cell := _world.position_to_cell(world_position)
	_hud.show_hex(cell)
	var player := _world.player
	# Nothing is known for sure about a hex out of sight (the tree may be gone): tapping it walks
	# towards it. Unexplored hexes too.
	if not _world.in_sight(cell) and cell != player.next_cell():
		_walk_to(screen_position)
		return
	# A long press opens the full menu, Observe at its end; a tap does the main action, or opens
	# the menu (without Observe) where there is none; a plain hex walks (docs/design/ui.md).
	if cell == player.next_cell():
		var own := _world.rules.self_actions(player)
		own.append_array(_world.rules.cell_actions(cell))
		_open_menu(cell, own if long_press else _without_observe(own), "You", long_press)
		return
	var actions := _world.rules.cell_actions(cell)
	if long_press:
		if _world.is_passable(cell):
			actions.push_front(WALK_HERE)
		_open_menu(cell, actions, _world.describe(cell), true)
		return
	var main := _world.rules.main_action(player, cell)
	if not main.is_empty():
		_world.show_marker(cell)
		_pending_menu = {cell = cell, act = main, at = Time.get_ticks_msec()}
		return
	# Without a main action, a hex one can walk onto is walked onto (its small extras, like crabs,
	# are in the long-press menu); one that can't be walked onto shows its menu.
	actions = _without_observe(actions)
	if not actions.is_empty() and not _world.is_passable(cell):
		_open_menu(cell, actions, _world.describe(cell), false)
		return
	var plan := _world.plan_walk(_world.player, cell)
	if plan.is_empty():
		_hud.show_message("Can't go there")
		return
	_world.show_marker(cell)
	_world.player.command(plan.path)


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
			if not player.is_busy():
				_world.hide_marker()
			return
	_on_action_chosen(act, cell, 1)


## A long press opens the menu at once; a tap marks the hex at once and opens the menu a moment
## later (MENU_DELAY).
func _open_menu(cell: Vector2i, actions: Array[String], title: String, now: bool) -> void:
	if now:
		_show_action_menu(cell, actions, title)
	else:
		_world.show_marker(cell)
		_pending_menu = {cell = cell, actions = actions, title = title, at = Time.get_ticks_msec()}


func _cancel_pending_menu() -> void:
	if _pending_menu.is_empty():
		return
	_pending_menu = {}
	if not _world.player.is_busy():
		_world.hide_marker()


## A double tap walks to any hex: one that can't be walked onto, as close as possible.
func _walk_to(screen_position: Vector2) -> void:
	_close_action_menu()
	_hud.close_settings()
	var world_position := get_viewport().get_canvas_transform().affine_inverse() * screen_position
	var cell := _world.position_to_cell(world_position)
	var plan := _world.plan_walk_near(_world.player, cell)
	if plan.is_empty():
		if cell != _world.player.next_cell():
			_hud.show_message("Can't go there")
		return
	_world.show_marker(cell)
	_world.player.command(plan.path)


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
	_world.show_marker(cell)
	GameClock.hold("menu")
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
	# "cook:raw_fish": an action and what it is done with.
	var food := id.get_slice(":", 1) if id.contains(":") else ""
	id = id.get_slice(":", 0)
	var plan := _world.plan_walk(_world.player, cell) if id == WALK_HERE else _world.plan_action(_world.player, cell, id)
	if not food.is_empty() and plan.has("action"):
		plan.action.food = food
	if times > 1 and plan.has("action"):
		plan.action.repeat = times
	if plan.is_empty():
		_world.hide_marker()
		_hud.show_message("Can't get there")
		return
	_world.show_marker(cell)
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
	_world.show_marker(cell)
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


func _on_wait_pressed() -> void:
	var player := _world.player
	player.command([], _world.rules.make_task("wait", player.next_cell()))


func _on_player_task_changed(text: String) -> void:
	GameClock.action_minutes = _world.player.current_task_minutes()
	GameClock.walking = _world.player.current_task().get("kind") == "walk"
	if text.is_empty() and not _hud.is_menu_open():
		_world.hide_marker()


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
