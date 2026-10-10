class_name Hud
extends CanvasLayer
## On-screen UI. Lives on its own layer so the world never depends on screen layout.
## Sizes are in dp, like an Android app: 1 dp = screen dpi / 160 pixels.

signal wait_pressed
signal action_chosen(id: String, cell: Vector2i)
signal menu_closed

const MESSAGE_SECONDS := 1.5
## Desktop monitors report a low dpi; keep the HUD readable there when testing.
const MIN_DP := 1.5
## Size of a tool icon on an action button, and the space around it.
const ICON_DP := 24.0
const ICON_PADDING_DP := 8.0

var _character: Character
var _items := {}
## Pixels per dp.
var _dp := 1.0
var _hex := Vector2i.ZERO
var _menu_cell := Vector2i.ZERO
var _message_left := 0.0
var _icon_cache := {}

@onready var _margin: MarginContainer = $Margin
@onready var _clock: Label = %Clock
@onready var _status: Label = %Status
@onready var _inventory: Label = %Inventory
@onready var _task: Label = %Task
@onready var _debug: Label = %Debug
@onready var _menu: PanelContainer = %ActionMenu
@onready var _menu_title: Label = %MenuTitle
@onready var _menu_list: HBoxContainer = %MenuList
@onready var _event: PanelContainer = %EventPanel
@onready var _event_title: Label = %EventTitle
@onready var _event_text: Label = %EventText
@onready var _model: Button = %Model
@onready var _pause: Button = %Pause


func _ready() -> void:
	_items = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	_apply_scale(maxf(MIN_DP, DisplayServer.screen_get_dpi() / 160.0))
	%Wait.pressed.connect(wait_pressed.emit)
	_model.pressed.connect(_on_model_pressed)
	_pause.pressed.connect(_on_pause_pressed)
	%EventOk.pressed.connect(_on_event_ok_pressed)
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


func item_name(id: String) -> String:
	return _items[id].name if _items.has(id) else id


func show_hex(cell: Vector2i) -> void:
	_hex = cell
	_update_debug()


func show_message(text: String) -> void:
	_task.text = text
	_message_left = MESSAGE_SECONDS


## Shows the actions for a hex as a full-width row of equal buttons (tool icon, then text):
## above the hex if there is room on screen, otherwise below it.
## options: [{id, label, tool, enabled, reason}]; above/below are screen points.
func show_actions(title: String, options: Array, cell: Vector2i, above: Vector2, below: Vector2) -> void:
	_menu_cell = cell
	_menu_title.text = title
	for child in _menu_list.get_children():
		_menu_list.remove_child(child)
		child.queue_free()
	for option: Dictionary in options:
		var button := Button.new()
		button.text = option.label if option.enabled else "%s\n%s" % [option.label, option.reason]
		button.icon = _scaled_icon(option.tool)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_stretch_ratio = 1.0
		button.disabled = not option.enabled
		_style_button(button)
		var id: String = option.id
		button.pressed.connect(func() -> void:
			_menu.hide()
			action_chosen.emit(id, _menu_cell))
		_menu_list.add_child(button)
	_menu.show()
	var side := _margin.get_theme_constant("margin_left")
	var screen_width := get_viewport().get_visible_rect().size.x
	_menu.size = Vector2(screen_width - 2 * side, 0)
	_menu.reset_size()
	_menu.size.x = screen_width - 2 * side
	var height := _menu.get_combined_minimum_size().y
	var gap := 4.0 * _dp
	var top_limit: float = $Margin/Layout/Info.get_global_rect().position.y
	var bottom_limit: float = $Margin/Layout/Bottom.get_global_rect().position.y - gap
	var y := above.y - gap - height
	if y < top_limit:
		y = minf(below.y + gap, bottom_limit - height)
	_menu.position = Vector2(side, y).round()


func hide_actions() -> void:
	_menu.hide()
	menu_closed.emit()


func is_action_menu_open() -> bool:
	return _menu.visible


## True while the action menu or an event covers part of the screen.
func is_menu_open() -> bool:
	return _menu.visible or _event.visible


## Pixel-art icons are tiny: scaled up by a whole number (sharp pixels) to about ICON_DP,
## with ICON_PADDING_DP of empty space around them.
func _scaled_icon(name: String) -> Texture2D:
	if not _icon_cache.has(name):
		var image: Image = load("res://art/placeholder/icons/%s.png" % name).get_image()
		var factor := maxi(1, roundi(ICON_DP * _dp / image.get_width()))
		image.resize(image.get_width() * factor, image.get_height() * factor, Image.INTERPOLATE_NEAREST)
		var pad := roundi(ICON_PADDING_DP * _dp)
		var padded := Image.create(image.get_width() + 2 * pad, image.get_height() + 2 * pad, false, image.get_format())
		padded.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(pad, pad))
		_icon_cache[name] = ImageTexture.create_from_image(padded)
	return _icon_cache[name]


## Shows an event (a predator attack, a storm...) and holds the clock until it is dismissed.
func show_event(title: String, text: String) -> void:
	_event_title.text = title
	_event_text.text = text
	_event.show()
	GameClock.hold("event")


func _on_event_ok_pressed() -> void:
	_event.hide()
	GameClock.release("event")


func _process(delta: float) -> void:
	_update_clock()
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0 and not _character.is_busy():
			_task.text = ""


func _apply_scale(dp: float) -> void:
	_dp = dp
	var theme := Theme.new()
	theme.default_font_size = _px(14)
	theme.set_color("font_outline_color", "Label", Color(0.1, 0.06, 0.03))
	theme.set_constant("outline_size", "Label", _px(3))
	_margin.theme = theme
	for side in ["left", "right", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, _px(12))
	_margin.add_theme_constant_override("margin_top", _px(32))
	_clock.add_theme_font_size_override("font_size", _px(22))
	_menu_title.add_theme_font_size_override("font_size", _px(16))
	_event_title.add_theme_font_size_override("font_size", _px(16))
	_menu_list.add_theme_constant_override("separation", _px(8))
	_menu.theme = theme
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.11, 0.13, 0.17, 0.95)
	panel.set_corner_radius_all(_px(12))
	panel.set_content_margin_all(_px(8))
	for overlay: PanelContainer in [_menu, _event]:
		overlay.add_theme_stylebox_override("panel", panel)
	for button: Button in [%Wait, %EventOk, _model, _pause]:
		_style_button(button)


## dp to whole pixels.
func _px(dp: float) -> int:
	return roundi(dp * _dp)


func _style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(_px(48), _px(48))
	button.add_theme_font_size_override("font_size", _px(14))


func _update_clock() -> void:
	var text := GameClock.time_text()
	if GameClock.is_fast_forwarding():
		text += "   »%d×" % int(GameClock.FAST_FORWARD)
	elif GameClock.model == GameClock.Model.REAL_TIME and (GameClock.paused or GameClock.is_held()):
		text += "   paused"
	_clock.text = text


func _update_status() -> void:
	_status.text = "Water %d%%" % roundi(_character.needs.water)
	var lines := []
	for item: String in _character.inventory:
		lines.append("%s  %d" % [item_name(item), _character.inventory[item]])
	_inventory.text = "\n".join(lines)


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
