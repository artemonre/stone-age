class_name Hud
extends CanvasLayer
## On-screen UI. Lives on its own layer so the world never depends on screen layout.
## Sizes are in dp, like an Android app: 1 dp = screen dpi / 160 pixels.

signal wait_pressed
signal action_chosen(id: String, cell: Vector2i, times: int)
signal menu_closed
signal task_requested(task: Dictionary)

## The settings gear (generated: 8 teeth, a hole in the middle), drawn smooth by vector_icon().
const COG_SVG := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path fill="#3a2a1c" fill-rule="evenodd" stroke="#3a2a1c" stroke-width="1.2" stroke-linejoin="round" d="M 20.008 8.866 L 22.744 9.643 L 22.744 14.357 L 20.008 15.134 L 19.879 15.446 L 21.264 17.931 L 17.931 21.264 L 15.446 19.879 L 15.134 20.008 L 14.357 22.744 L 9.643 22.744 L 8.866 20.008 L 8.554 19.879 L 6.069 21.264 L 2.736 17.931 L 4.121 15.446 L 3.992 15.134 L 1.256 14.357 L 1.256 9.643 L 3.992 8.866 L 4.121 8.554 L 2.736 6.069 L 6.069 2.736 L 8.554 4.121 L 8.866 3.992 L 9.643 1.256 L 14.357 1.256 L 15.134 3.992 L 15.446 4.121 L 17.931 2.736 L 21.264 6.069 L 19.879 8.554 Z M 15.600 12.000 A 3.600 3.600 0 1 0 8.400 12.000 A 3.600 3.600 0 1 0 15.600 12.000 Z"/></svg>'
## Lines in the message log at the bottom of the screen.
const MESSAGE_LINES := 3
## Desktop monitors report a low dpi; keep the HUD readable there when testing.
const MIN_DP := 1.5
## Size of a tool icon on an action button, and the space around it.
const ICON_DP := 24.0
const ICON_PADDING_DP := 8.0
## Action buttons per row: as many as fit at about this width, between 2 and 4.
const MENU_BUTTON_DP := 110.0
const NEEDS := ["temperature", "water", "food", "rest"]
const NEED_COLORS := {
	health = Color(0.85, 0.25, 0.25),
	water = Color(0.3, 0.6, 0.95),
	food = Color(0.9, 0.65, 0.25),
	rest = Color(0.65, 0.5, 0.9),
}
const PARTS_OF_DAY := [[5.0, "Night"], [11.0, "Morning"], [14.0, "Noon"], [18.0, "Afternoon"], [21.0, "Evening"], [24.0, "Night"]]

var _character: Character
var _world: World
## Pixels per dp.
var _dp := 1.0
var _hex := Vector2i.ZERO
var _menu_cell := Vector2i.ZERO
## The message log on screen: [{text, link}], oldest first.
var _log: Array[Dictionary] = []
var _icon_cache := {}
var _bars := {}
var _window: CharacterWindow
var _event_action := Callable()
## What the action menu shows, to go back to it from the counter.
var _menu_args := []

@onready var _margin: MarginContainer = $Margin
@onready var _clock: Label = %Clock
@onready var _health_row: HBoxContainer = %HealthRow
@onready var _conditions: HBoxContainer = %Conditions
@onready var _needs: GridContainer = %Needs
@onready var _task: Label = %Task
@onready var _message: Label = %Message
@onready var _debug: Label = %Debug
@onready var _menu: PanelContainer = %ActionMenu
@onready var _menu_title: Label = %MenuTitle
@onready var _menu_list: GridContainer = %MenuList
@onready var _event: PanelContainer = %EventPanel
@onready var _event_title: Label = %EventTitle
@onready var _event_text: Label = %EventText
@onready var _model: Button = %Model
@onready var _pause: Button = %Pause
@onready var _settings: PanelContainer = %SettingsPanel


func _ready() -> void:
	# STONEAGE_DP lets a desktop run use a phone's scale when testing.
	var forced := OS.get_environment("STONEAGE_DP")
	_apply_scale(float(forced) if not forced.is_empty() else maxf(MIN_DP, DisplayServer.screen_get_dpi() / 160.0))
	%Wait.pressed.connect(func() -> void:
		close_settings()
		wait_pressed.emit())
	# The bottom bar: each button opens its tab of the character window.
	%CharacterButton.pressed.connect(func() -> void: open_window("body", _character.cell))
	%InventoryButton.pressed.connect(func() -> void: open_window("inventory", _character.cell))
	%MakeButton.pressed.connect(func() -> void: open_window("make", _character.cell))
	%Settings.pressed.connect(_toggle_settings)
	_model.pressed.connect(func() -> void:
		_on_model_pressed()
		close_settings())
	_pause.pressed.connect(func() -> void:
		_on_pause_pressed()
		close_settings())
	%EventOk.pressed.connect(_on_event_ok_pressed)
	_update_controls()
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_update_debug)
	add_child(timer)
	_update_debug()


func setup(character: Character, world: World) -> void:
	_character = character
	_world = world
	_bars.health = _make_bar("heart", NEED_COLORS.health, _health_row)
	for need: String in NEEDS:
		_bars[need] = _make_bar(need if need != "water" else "drink", NEED_COLORS.get(need, Color.WHITE), _needs)
	character.stats_changed.connect(_update_bars)
	character.body.conditions_changed.connect(_update_condition_icons)
	character.task_changed.connect(func(text: String) -> void: _task.text = text)
	character.message.connect(show_message)
	character.codex_message.connect(show_message)
	_message.gui_input.connect(_on_message_input)
	world.message.connect(show_message)
	_window = CharacterWindow.new()
	add_child(_window)
	_window.setup(self, character, world)
	_window.task_requested.connect(task_requested.emit)
	_update_bars()
	_update_condition_icons()


## dp to whole pixels.
func px(dp: float) -> int:
	return roundi(dp * _dp)


## A pixel-art icon scaled by a whole number (sharp pixels) to about size_dp, with padding around it.
func icon(name: String, size_dp := ICON_DP, padding_dp := ICON_PADDING_DP) -> Texture2D:
	var key := "%s/%s/%s" % [name, size_dp, padding_dp]
	if not _icon_cache.has(key):
		var image: Image = load("res://art/placeholder/icons/%s.png" % name).get_image()
		var factor := maxi(1, roundi(size_dp * _dp / image.get_width()))
		image.resize(image.get_width() * factor, image.get_height() * factor, Image.INTERPOLATE_NEAREST)
		var pad := roundi(padding_dp * _dp)
		var padded := Image.create(image.get_width() + 2 * pad, image.get_height() + 2 * pad, false, image.get_format())
		padded.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(pad, pad))
		_icon_cache[key] = ImageTexture.create_from_image(padded)
	return _icon_cache[key]


## A smooth (not pixel-art) icon from SVG text on a 24x24 canvas, rendered at this screen's
## size so it stays sharp at any scale.
func vector_icon(svg: String, size_dp: float) -> Texture2D:
	var key := "svg%d/%s" % [svg.hash(), size_dp]
	if not _icon_cache.has(key):
		var image := Image.new()
		image.load_svg_from_string(svg, px(size_dp) / 24.0)
		_icon_cache[key] = ImageTexture.create_from_image(image)
	return _icon_cache[key]


func panel_style() -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Palette.PAPER
	panel.border_color = Palette.BORDER
	panel.set_border_width_all(px(2))
	panel.set_corner_radius_all(px(10))
	panel.set_content_margin_all(px(8))
	return panel


## The look of panels and everything on them: paper, ink, paper buttons.
var paper_theme: Theme


func _make_themes() -> Theme:
	var map := Theme.new()
	map.default_font_size = px(14)
	map.set_color("font_outline_color", "Label", Color(0.1, 0.06, 0.03))
	map.set_constant("outline_size", "Label", px(3))
	_paper_buttons(map)
	paper_theme = Theme.new()
	paper_theme.default_font_size = px(14)
	paper_theme.set_color("font_color", "Label", Palette.INK)
	paper_theme.set_constant("outline_size", "Label", 0)
	_paper_buttons(paper_theme)
	return map


## Buttons drawn as a deeper shade of paper with a brown edge; ink text.
func _paper_buttons(theme: Theme) -> void:
	var looks := {normal = Palette.PAPER_DEEP, hover = Palette.PAPER_HOVER, pressed = Palette.PAPER_PRESSED,
		disabled = Palette.PAPER, focus = Palette.PAPER_DEEP}
	for state: String in looks:
		var box := StyleBoxFlat.new()
		box.bg_color = looks[state]
		box.border_color = Palette.BORDER if state != "disabled" else Color(Palette.BORDER, 0.5)
		box.set_border_width_all(px(1))
		box.set_corner_radius_all(px(6))
		box.set_content_margin_all(px(4))
		if state == "focus":
			box.draw_center = false
		theme.set_stylebox(state, "Button", box)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(key, "Button", Palette.INK)
	theme.set_color("font_disabled_color", "Button", Color(Palette.INK_SOFT, 0.7))
	theme.set_constant("outline_size", "Button", 0)


func show_hex(cell: Vector2i) -> void:
	_hex = cell
	_update_debug()


## Where the character window goes: between the health bar and the message line (it covers
## the need bars for now).
func window_area() -> Rect2:
	var top := _health_row.get_global_rect().end.y + px(6)
	var bottom := _message.get_global_rect().position.y - px(6)
	return Rect2(0, top, get_viewport().get_visible_rect().size.x, maxf(px(200), bottom - top))


## Messages are a log: the last MESSAGE_LINES stay on screen, newest at the bottom; each new
## one pushes the oldest out. A message about something new in the codex (`link`) opens its
## entry when the log is tapped, while it is still on screen.
func show_message(text: String, link := "") -> void:
	_log.append({text = text, link = link})
	if _log.size() > MESSAGE_LINES:
		_log = _log.slice(-MESSAGE_LINES)
	_message.text = "\n".join(_log.map(func(m: Dictionary) -> String: return m.text))
	_message.mouse_filter = Control.MOUSE_FILTER_STOP if not _newest_link().is_empty() else Control.MOUSE_FILTER_IGNORE


func _newest_link() -> String:
	for i in range(_log.size() - 1, -1, -1):
		if not str(_log[i].link).is_empty():
			return _log[i].link
	return ""


func _on_message_input(event: InputEvent) -> void:
	var link := _newest_link()
	if event is InputEventMouseButton and event.pressed and not link.is_empty():
		_window.open_codex(link)
		get_viewport().set_input_as_handled()


func open_window(tab: String, cell: Vector2i) -> void:
	hide_actions()
	_window.open(tab, cell)


## Shows the actions for a hex as full-width rows of equal buttons (tool icon, then text):
## above the hex if there is room on screen, otherwise below it.
## options: [{id, label, tool, enabled, reason, repeat}]; above/below are screen points.
## An action that can be done several times gets a "×" beside it for how many.
func show_actions(title: String, options: Array, cell: Vector2i, above: Vector2, below: Vector2) -> void:
	_menu_cell = cell
	_menu_args = [title, options, cell, above, below]
	_menu_title.text = title
	_menu_title.show()
	for child in _menu_list.get_children():
		_menu_list.remove_child(child)
		child.queue_free()
	var fit := clampi(int(get_viewport().get_visible_rect().size.x / px(MENU_BUTTON_DP)), 2, 4)
	_menu_list.columns = mini(fit, maxi(1, options.size()))
	for option: Dictionary in options:
		var button := Button.new()
		button.text = option.label if option.enabled else "%s\n%s" % [option.label, option.reason]
		button.icon = icon(option.tool)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not option.enabled
		_style_button(button)
		var id: String = option.id
		button.pressed.connect(func() -> void:
			_menu.hide()
			action_chosen.emit(id, _menu_cell, 1))
		var times: int = option.get("repeat", 1)
		if not option.enabled or times <= 1:
			_menu_list.add_child(button)
			continue
		var pair := HBoxContainer.new()
		pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_theme_constant_override("separation", px(2))
		pair.add_child(button)
		var more := Button.new()
		more.text = "×"
		more.custom_minimum_size = Vector2(px(30), px(48))
		more.add_theme_font_size_override("font_size", px(18))
		var start: int = option.get("repeat_start", times)
		var gain: Dictionary = option.get("repeat_yield", {})
		more.pressed.connect(func() -> void: _show_count(id, option.label, times, start, gain))
		pair.add_child(more)
		_menu_list.add_child(pair)
	_place_menu(above, below)


## The menu turns into a counter for how many times to do an action.
func _show_count(id: String, label: String, most: int, start := -1, gain := {}) -> void:
	for child in _menu_list.get_children():
		_menu_list.remove_child(child)
		child.queue_free()
	_menu_title.hide()
	_menu_list.columns = 1
	var picker := CountPicker.new()
	picker.setup(self, label, most, start, gain)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.chosen.connect(func(times: int) -> void:
		_menu.hide()
		action_chosen.emit(id, _menu_cell, times))
	picker.cancelled.connect(func() -> void: show_actions.callv(_menu_args))
	_menu_list.add_child(picker)
	_place_menu(_menu_args[3], _menu_args[4])


func _place_menu(above: Vector2, below: Vector2) -> void:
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


## True while the action menu, the character window, settings or an event covers part of the screen.
func is_menu_open() -> bool:
	return _menu.visible or _event.visible or _settings.visible or (_window != null and _window.visible)


## Settings drop down under their button at the top right; the game waits while they are open.
func _toggle_settings() -> void:
	if _settings.visible:
		close_settings()
		return
	hide_actions()
	_update_controls()
	_settings.show()
	_settings.reset_size()
	var button: Button = %Settings
	var rect := button.get_global_rect()
	_settings.position = Vector2(rect.end.x - _settings.size.x, rect.end.y + px(4)).round()
	GameClock.hold("settings")


func close_settings() -> void:
	if _settings.visible:
		_settings.hide()
		GameClock.release("settings")


## Shows an event (a predator attack, a storm, a death) and holds the clock until it is
## dismissed. `action` runs when the button is pressed.
func show_event(title: String, text: String, button := "OK", action := Callable()) -> void:
	hide_actions()
	if _window and _window.visible:
		_window.close()
	_event_title.text = title
	_event_text.text = text
	%EventOk.text = button
	_event_action = action
	_event.show()
	GameClock.hold("event")


func _on_event_ok_pressed() -> void:
	_event.hide()
	GameClock.release("event")
	if _event_action.is_valid():
		_event_action.call()


func _process(delta: float) -> void:
	_update_clock()


func _apply_scale(dp: float) -> void:
	_dp = dp
	var theme := _make_themes()
	_margin.theme = theme
	for side in ["left", "right", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, px(12))
	_margin.add_theme_constant_override("margin_top", px(32))
	_clock.add_theme_font_size_override("font_size", px(20))
	_message.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_menu_title.add_theme_font_size_override("font_size", px(16))
	_event_title.add_theme_font_size_override("font_size", px(16))
	_menu_list.add_theme_constant_override("h_separation", px(8))
	_menu_list.add_theme_constant_override("v_separation", px(8))
	_needs.add_theme_constant_override("h_separation", px(12))
	_menu.theme = paper_theme
	_settings.theme = paper_theme
	_event.theme = paper_theme
	_menu_title.add_theme_color_override("font_color", Palette.TITLE)
	_event_title.add_theme_color_override("font_color", Palette.TITLE)
	for overlay: PanelContainer in [_menu, _event, _settings]:
		overlay.add_theme_stylebox_override("panel", panel_style())
	for button: Button in [%CharacterButton, %InventoryButton, %MakeButton, %Wait, %EventOk, %Settings, _model, _pause]:
		_style_button(button)
	# The bottom bar: text only, the three buttons sharing the width.
	for button: Button in [%CharacterButton, %InventoryButton, %MakeButton]:
		button.custom_minimum_size.x = 0
	_clock.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Settings: just a cog.
	var settings: Button = %Settings
	settings.text = ""
	settings.icon = vector_icon(COG_SVG, 24.0)
	settings.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings.tooltip_text = "Settings"
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model.custom_minimum_size.x = px(160)


func _style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(px(48), px(48))
	button.add_theme_font_size_override("font_size", px(14))
	# Text that doesn't fit is shortened with "…" instead of pushing the screen wider.
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## An icon and a bar, added to a parent; returns {bar, fill} for updating.
func _make_bar(icon_name: String, color: Color, parent: Container) -> Dictionary:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = icon(icon_name, 16.0, 0.0)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(picture)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size = Vector2(0, px(8))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.45)
	back.set_corner_radius_all(px(4))
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(px(4))
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	parent.add_child(row)
	return {bar = bar, fill = fill, picture = picture}


func _update_bars() -> void:
	var body := _character.body
	_bars.health.bar.value = body.health
	# X-man mode: there is no health at all.
	_bars.health.bar.visible = not body.immortal
	_bars.health.picture.visible = not body.immortal
	for need: String in ["water", "food", "rest"]:
		_bars[need].bar.value = body.needs[need]
	# Temperature: the bar shows the value; colour shows cold (blue), fine (green), hot (red).
	var t: float = body.needs.temperature
	_bars.temperature.bar.value = t
	var color := Color(0.4, 0.8, 0.4)
	if t < 35.0:
		color = Color(0.45, 0.7, 1.0)
	elif t > 65.0:
		color = Color(0.95, 0.4, 0.25)
	_bars.temperature.fill.bg_color = color


func _update_condition_icons() -> void:
	for child in _conditions.get_children():
		child.queue_free()
	var icons: Array[String] = []
	if _character.body.hunger() != Body.Hunger.FED:
		icons.append("food")
	for c in _character.body.conditions:
		icons.append(Data.conditions[c.type].icon)
	# The row of condition icons sits above the health bar, and takes no room when empty.
	_conditions.visible = not icons.is_empty()
	for name in icons:
		var button := TextureButton.new()
		button.texture_normal = icon(name, 20.0, 2.0)
		button.pressed.connect(func() -> void: open_window("body", _character.cell))
		_conditions.add_child(button)


func _update_clock() -> void:
	var text := GameClock.time_text() if _character == null or _character.knows_time() else _part_of_day()
	if Weather.raining:
		text += "   ·   Rain"
	if GameClock.is_fast_forwarding():
		text += "   »%d×" % int(GameClock.FAST_FORWARD)
	elif GameClock.model == GameClock.Model.REAL_TIME and (GameClock.paused or GameClock.is_held()):
		text += "   paused"
	_clock.text = text


## Without a watch, only the sun tells the time.
func _part_of_day() -> String:
	var hour := GameClock.hour()
	for part: Array in PARTS_OF_DAY:
		if hour < part[0]:
			return "Day %d  ·  %s" % [GameClock.day(), part[1]]
	return "Day %d" % GameClock.day()


func _update_debug() -> void:
	_debug.text = "hex %d,%d   ·   %d FPS   ·   v%s" % [
		_hex.x, _hex.y, Engine.get_frames_per_second(),
		ProjectSettings.get_setting("application/config/version")]
	# Errors show here in red, so they can be read on a phone without a computer.
	var errors := Errors.last()
	if not errors.is_empty():
		_debug.text += "\n" + "\n".join(errors)
		_debug.add_theme_color_override("font_color", Palette.BAD.lightened(0.4))
	_debug.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _update_controls() -> void:
	var real_time := GameClock.model == GameClock.Model.REAL_TIME
	_model.text = "Time: real-time" if real_time else "Time: action-time"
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
