class_name Hud
extends CanvasLayer
## On-screen UI. Lives on its own layer so the world never depends on screen layout.
## Sizes are designed for a 270 px wide screen and scaled by a whole number.

signal zoom_in_pressed
signal zoom_out_pressed
signal wait_pressed

const DESIGN_WIDTH := 270.0
const MESSAGE_SECONDS := 1.5

var _character: Character
var _hex := Vector2i.ZERO
var _message_left := 0.0

@onready var _margin: MarginContainer = $Margin
@onready var _clock: Label = %Clock
@onready var _status: Label = %Status
@onready var _task: Label = %Task
@onready var _debug: Label = %Debug
@onready var _model: Button = %Model
@onready var _pause: Button = %Pause


func _ready() -> void:
	_apply_scale(maxi(1, int(get_viewport().get_visible_rect().size.x / DESIGN_WIDTH)))
	%ZoomIn.pressed.connect(zoom_in_pressed.emit)
	%ZoomOut.pressed.connect(zoom_out_pressed.emit)
	%Wait.pressed.connect(wait_pressed.emit)
	_model.pressed.connect(_on_model_pressed)
	_pause.pressed.connect(_on_pause_pressed)
	GameClock.ticked.connect(func(_m: float) -> void: _update_clock())
	_update_clock()
	_update_controls()
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_update_debug)
	add_child(timer)
	_update_debug()


func setup(character: Character) -> void:
	_character = character
	character.stats_changed.connect(_update_status)
	character.task_changed.connect(func(text: String) -> void: _task.text = text)
	_update_status()


func show_hex(cell: Vector2i) -> void:
	_hex = cell
	_update_debug()


func show_message(text: String) -> void:
	_task.text = text
	_message_left = MESSAGE_SECONDS


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0 and not _character.is_busy():
			_task.text = ""


func _apply_scale(s: int) -> void:
	var theme := Theme.new()
	theme.default_font_size = 9 * s
	theme.set_color("font_outline_color", "Label", Color(0.1, 0.06, 0.03))
	theme.set_constant("outline_size", "Label", 2 * s)
	_margin.theme = theme
	for side in ["left", "right", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, 6 * s)
	_margin.add_theme_constant_override("margin_top", 14 * s)
	_clock.add_theme_font_size_override("font_size", 14 * s)
	for button: Button in [%ZoomIn, %ZoomOut, %Wait, _model, _pause]:
		button.custom_minimum_size = Vector2(24, 20) * s
		button.add_theme_font_size_override("font_size", 10 * s)


func _update_clock() -> void:
	_clock.text = GameClock.time_text()


func _update_status() -> void:
	_status.text = "Water %d%%   ·   Wood %d" % [
		roundi(_character.needs.water), _character.inventory.get("wood", 0)]


func _update_debug() -> void:
	_debug.text = "hex %d,%d   ·   %d FPS   ·   v%s" % [
		_hex.x, _hex.y, Engine.get_frames_per_second(),
		ProjectSettings.get_setting("application/config/version")]


func _update_controls() -> void:
	var real_time := GameClock.model == GameClock.Model.REAL_TIME
	_model.text = "Real-time" if real_time else "Action-time"
	_pause.visible = real_time
	_pause.text = "Resume" if GameClock.paused else "Pause"


func _on_model_pressed() -> void:
	var real_time := GameClock.model == GameClock.Model.REAL_TIME
	GameClock.model = GameClock.Model.ACTION_TIME if real_time else GameClock.Model.REAL_TIME
	GameClock.paused = false
	_update_controls()


func _on_pause_pressed() -> void:
	GameClock.paused = not GameClock.paused
	_update_controls()
