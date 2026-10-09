extends Node2D
## Root scene: puts the world, the camera and the HUD together, and turns
## taps and drags into camera moves and commands for the main character.

## The camera zoom is the pixel scale, so it stays a whole number.
const MIN_ZOOM := 2
const MAX_ZOOM := 10
## Hexes across the screen at the default zoom.
const DEFAULT_HEXES_ACROSS := 8
const HEX_STEP_X := 24 # horizontal distance between hex columns, in art pixels
## How far (in screen pixels) a press may move and still count as a tap.
const TAP_SLOP := 24.0

var _zoom := 4
var _pressed := false
var _dragging := false
var _press_position := Vector2.ZERO

@onready var _world: World = $World
@onready var _camera: Camera2D = $Camera
@onready var _hud: Hud = $HUD


func _ready() -> void:
	var width := get_viewport_rect().size.x
	_set_zoom(int(width / (DEFAULT_HEXES_ACROSS * HEX_STEP_X + 8)))
	_camera.position = _world.player.position
	_clamp_camera()
	_hud.setup(_world.player)
	_hud.zoom_in_pressed.connect(func() -> void: _set_zoom(_zoom + 1))
	_hud.zoom_out_pressed.connect(func() -> void: _set_zoom(_zoom - 1))
	_hud.wait_pressed.connect(_on_wait_pressed)
	_world.player.task_changed.connect(_on_player_task_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			_dragging = false
			_press_position = event.position
		elif _pressed:
			_pressed = false
			if not _dragging:
				_tap(event.position)
	elif event is InputEventMouseMotion and _pressed:
		if not _dragging and event.position.distance_to(_press_position) > TAP_SLOP:
			_dragging = true
		if _dragging:
			_camera.position -= event.relative / _camera.zoom
			_clamp_camera()


func _tap(screen_position: Vector2) -> void:
	var world_position := get_viewport().get_canvas_transform().affine_inverse() * screen_position
	var cell := _world.position_to_cell(world_position)
	_hud.show_hex(cell)
	var plan := _world.plan_tap(_world.player, cell)
	if plan.is_empty():
		_hud.show_message("Can't go there")
		return
	_world.show_marker(cell)
	_world.player.command(plan.path, plan.get("action", {}))


func _on_wait_pressed() -> void:
	var player := _world.player
	player.command([], _world.make_action("wait", player.next_cell()))


func _on_player_task_changed(text: String) -> void:
	if text.is_empty():
		_world.hide_marker()


func _set_zoom(zoom: int) -> void:
	_zoom = clampi(zoom, MIN_ZOOM, MAX_ZOOM)
	_camera.zoom = Vector2(_zoom, _zoom)
	_clamp_camera()


func _clamp_camera() -> void:
	var rect := _world.get_map_rect()
	_camera.position = _camera.position.clamp(rect.position, rect.end)
