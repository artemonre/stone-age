class_name Hud
extends CanvasLayer
## On-screen UI. Lives on its own layer so the world never depends on screen layout.
## Sizes are in dp, like an Android app: 1 dp = screen dpi / 160 pixels.

signal wait_pressed
signal restart_pressed
signal action_chosen(id: String, cell: Vector2i, times: int)
signal menu_closed
signal task_requested(task: Dictionary)
## Placing a building: chosen in the Build window, then confirmed or cancelled on the map.
signal build_requested(id: String)
signal build_confirmed
signal build_cancelled

## The settings gear (generated: 8 teeth, a hole in the middle), drawn smooth by vector_icon().
const COG_SVG := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path fill="#3a2a1c" fill-rule="evenodd" stroke="#3a2a1c" stroke-width="1.2" stroke-linejoin="round" d="M 20.008 8.866 L 22.744 9.643 L 22.744 14.357 L 20.008 15.134 L 19.879 15.446 L 21.264 17.931 L 17.931 21.264 L 15.446 19.879 L 15.134 20.008 L 14.357 22.744 L 9.643 22.744 L 8.866 20.008 L 8.554 19.879 L 6.069 21.264 L 2.736 17.931 L 4.121 15.446 L 3.992 15.134 L 1.256 14.357 L 1.256 9.643 L 3.992 8.866 L 4.121 8.554 L 2.736 6.069 L 6.069 2.736 L 8.554 4.121 L 8.866 3.992 L 9.643 1.256 L 14.357 1.256 L 15.134 3.992 L 15.446 4.121 L 17.931 2.736 L 21.264 6.069 L 19.879 8.554 Z M 15.600 12.000 A 3.600 3.600 0 1 0 8.400 12.000 A 3.600 3.600 0 1 0 15.600 12.000 Z"/></svg>'
## Close: an X, drawn smooth by vector_icon().
const CLOSE_SVG := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path stroke="#3a2a1c" stroke-width="2.6" stroke-linecap="round" d="M 6 6 L 18 18 M 18 6 L 6 18"/></svg>'
## The quest steps shown under the bars, at most.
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
## The Walk choice in the action menu (docs/design/ui.md).
const WALK := "walk_here"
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
## Lays the settings out under the cog.
var _settings_box: AnchorBox
var _card_list: CardList
var _quest_lines: VBoxContainer
## The quest step on the main screen: name, what to do, the checklist (on a paper strip).
var _quest_panel: PanelContainer
## Holds the panel: as tall as the panel when there is room, shorter (scrolling) on a crowded
## small screen, so the HUD never grows past the screen.
var _quest_scroll: ScrollContainer
var _quest_shown := ""
## Hex, FPS and version, small, in the clock's row.
var _tech: Label
var _story: StoryScreen
var _end: EndScreen
## Points at the hex a quest step is about when it is off-screen.
var quest_arrow: QuestArrow
var _tutorial_button: Button
var _event_action := Callable()
## Continue / Stop for an interruption; the inventory can be opened meanwhile (it hides the
## question, and doing anything there counts as Stop).
var _choices: HBoxContainer
var _on_stop := Callable()
var _question_hidden := false
var _acted := false
## What the action menu shows, to go back to it from the counter.
var _menu_args := []
## The big Walk button at the top of the action menu, for hexes that can be walked onto.
var _walk: Button
## Back from a category's options to the hex's menu.
var _back: Button
## Placing a building: what it needs (top), and Build / Cancel with its name and text (bottom).
var _build_layer: MarginContainer
var _build_top: PanelContainer
var _build_bottom: PanelContainer
var _build_ok: Button
var _build_button: Button
## Whether the thirst icon is among the condition icons now.
var _thirst_icon := false
## A small card telling what an action needs (tapping an action that can't be done yet).
var _hint: PanelContainer
## Holds the hint card in the middle of the screen (containers size wrapped text properly).
var _hint_layer: CenterContainer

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
	# The bottom bar: each button opens its tab of the character window, or closes the window
	# when that tab is already open.
	%CharacterButton.pressed.connect(func() -> void: toggle_window("body"))
	%InventoryButton.pressed.connect(func() -> void: toggle_window("inventory"))
	%MakeButton.pressed.connect(func() -> void: toggle_window("make"))
	%Settings.pressed.connect(_toggle_settings)
	_model.pressed.connect(func() -> void:
		_on_model_pressed()
		close_settings())
	_pause.pressed.connect(func() -> void:
		_on_pause_pressed()
		close_settings())
	%Restart.pressed.connect(func() -> void:
		close_settings()
		restart_pressed.emit())
	# The tutorial again, from the next new game (docs/design/tutorial.md).
	_tutorial_button = Button.new()
	%Restart.add_sibling(_tutorial_button)
	%Restart.get_parent().move_child(_tutorial_button, %Restart.get_index())
	_tutorial_button.text = "Show the tutorial again"
	_style_button(_tutorial_button)
	_tutorial_button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_tutorial_button.pressed.connect(func() -> void:
		Prefs.set_value("tutorial_seen", false)
		close_settings()
		_update_controls()
		show_message("The tutorial will show in the next new game."))
	%EventOk.pressed.connect(_on_event_ok_pressed)
	_update_controls()
	# Hex, FPS and version: small, in the clock's row (errors stay below the bars, in red).
	_tech = Label.new()
	_tech.add_theme_font_size_override("font_size", px(10))
	_tech.modulate = Color(1, 1, 1, 0.7)
	_tech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# On a narrow screen it gives way to the clock (trimmed, never pushing the clock).
	_tech.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tech.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tech.clip_text = true
	_tech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock.add_sibling(_tech)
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
	# The quest steps open now, under the bars; a tap opens the Quests tab.
	_quest_panel = PanelContainer.new()
	var strip := panel_style()
	strip.bg_color = Color(Palette.PAPER, 0.85)
	strip.set_border_width_all(px(1))
	strip.set_corner_radius_all(px(6))
	strip.set_content_margin_all(px(6))
	_quest_panel.add_theme_stylebox_override("panel", strip)
	_quest_panel.theme = paper_theme
	_quest_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_quest_lines = VBoxContainer.new()
	_quest_lines.add_theme_constant_override("separation", px(2))
	_quest_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_panel.add_child(_quest_lines)
	_quest_panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			open_window("quests", _character.cell))
	_quest_scroll = ScrollContainer.new()
	_quest_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_quest_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_quest_scroll.add_child(_quest_panel)
	_quest_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_needs.add_sibling(_quest_scroll)
	# A tap on the bars opens the Body tab (the details of what the body needs).
	for bars: Control in [_health_row, _needs]:
		bars.mouse_filter = Control.MOUSE_FILTER_STOP
		bars.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
				open_window("body", _character.cell))
	for signal_name in ["started", "step_opened", "step_done", "finished"]:
		character.quests.connect(signal_name, func(_a = null, _b = null) -> void: update_quest_lines())
	update_quest_lines()
	character.body.conditions_changed.connect(_update_condition_icons)
	character.task_changed.connect(func(text: String) -> void: _task.text = text)
	character.message.connect(show_message)
	character.codex_message.connect(show_message)
	_message.gui_input.connect(_on_message_input)
	world.message.connect(show_message)
	_window = CharacterWindow.new()
	_window.setup(self, character, world)
	# The window takes the middle of the screen layout, where the map shows otherwise; it covers
	# the need bars and the task line while open.
	var spacer: Control = $Margin/Layout/Middle/MiddleBox/Spacer
	spacer.add_sibling(_window)
	_window.hide()
	_window.visibility_changed.connect(func() -> void:
		for part: Control in [spacer, _needs, _task]:
			part.visible = not _window.visible
		_debug.visible = not _window.visible and not _debug.text.is_empty()
		_quest_scroll.visible = not _window.visible and not _character.quests.open_steps().is_empty())
	_window.task_requested.connect(task_requested.emit)
	_choices = HBoxContainer.new()
	_choices.add_theme_constant_override("separation", px(8))
	%EventOk.get_parent().add_child(_choices)
	_choices.hide()
	character.inventory.changed.connect(_note_acted)
	world.storage_changed.connect(_note_acted)
	task_requested.connect(func(_t: Dictionary) -> void: _note_acted())
	_window.closed.connect(_on_window_closed)
	_window.build_requested.connect(build_requested.emit)
	# The Build button: just an icon, above Make, beside the message log.
	var message_row := HBoxContainer.new()
	var layout := _message.get_parent()
	layout.add_child(message_row)
	layout.move_child(message_row, _message.get_index())
	_message.reparent(message_row)
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_button = Button.new()
	_build_button.icon = icon("shelter", 24.0, 4.0)
	_build_button.tooltip_text = "Build"
	_style_button(_build_button)
	_build_button.size_flags_vertical = Control.SIZE_SHRINK_END
	# It opens the Build window, or closes it if it is open.
	_build_button.pressed.connect(func() -> void: toggle_window("build"))
	message_row.add_child(_build_button)
	# Placing a building: a panel at the top and one at the bottom, the map free between them.
	_build_layer = MarginContainer.new()
	_build_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "bottom"]:
		_build_layer.add_theme_constant_override("margin_" + side, px(12))
	_build_layer.add_theme_constant_override("margin_top", px(32))
	_build_layer.hide()
	add_child(_build_layer)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layer.add_child(column)
	# The top (clock, bars) and the bottom (messages, buttons) catch taps, their screen edges
	# too: none go through to the map.
	for part: Control in [%TopZone, %BottomZone]:
		part.mouse_filter = Control.MOUSE_FILTER_STOP
	_build_top = _paper_panel()
	# The settings drop down under the cog, laid out by an AnchorBox over the whole screen.
	_settings_box = AnchorBox.new()
	_settings_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_box.align = AnchorBox.Align.END
	_settings_box.gap = px(4)
	add_child(_settings_box)
	_settings.reparent(_settings_box)
	# Over everything: the list of cards (the phone's messages), and the story's text on black.
	_card_list = CardList.new()
	_card_list.setup(self)
	add_child(_card_list)
	_story = StoryScreen.new()
	_story.setup(self)
	add_child(_story)
	_end = EndScreen.new()
	_end.setup(self)
	add_child(_end)
	quest_arrow = QuestArrow.new()
	quest_arrow.setup(self)
	add_child(quest_arrow)
	# Under the panels, menus and windows.
	move_child(quest_arrow, 0)
	_story.move_to_front()
	_end.move_to_front()
	column.add_child(_build_top)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	_build_bottom = _paper_panel()
	column.add_child(_build_bottom)
	_walk = Button.new()
	_walk.text = "Walk"
	_style_button(_walk)
	_walk.custom_minimum_size.y = px(52)
	_walk.add_theme_font_size_override("font_size", px(18))
	_walk.pressed.connect(func() -> void:
		_menu.hide()
		action_chosen.emit(WALK, _menu_cell, 1))
	_menu_title.get_parent().add_child(_walk)
	_menu_title.get_parent().move_child(_walk, _menu_title.get_index() + 1)
	_back = Button.new()
	_back.text = "Back"
	_style_button(_back)
	_back.pressed.connect(func() -> void: show_actions.callv(_menu_args))
	_menu_title.get_parent().add_child(_back)
	# Added last, so the card shows above the character window too.
	_hint_layer = CenterContainer.new()
	_hint_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_layer.hide()
	add_child(_hint_layer)
	_hint = _paper_panel()
	var hint_style := panel_style()
	hint_style.bg_color = Palette.PAPER_HOVER
	hint_style.border_color = Palette.TITLE
	_hint.add_theme_stylebox_override("panel", hint_style)
	_hint_layer.add_child(_hint)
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
		# Tabs: the same, narrower at the sides, so five fit on a small phone.
		var tab_box: StyleBoxFlat = box.duplicate()
		tab_box.content_margin_left = px(1)
		tab_box.content_margin_right = px(1)
		theme.set_stylebox(state, "TabButton", tab_box)
	theme.set_type_variation("TabButton", "Button")
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(key, "Button", Palette.INK)
	theme.set_color("font_disabled_color", "Button", Color(Palette.INK_SOFT, 0.7))
	theme.set_constant("outline_size", "Button", 0)


func show_hex(cell: Vector2i) -> void:
	_hex = cell
	_update_debug()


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
		if link == "quests":
			open_window("quests", _character.cell)
		else:
			_window.open_codex(link)
		get_viewport().set_input_as_handled()


## Opens a tab of the character window (switching from another tab), or closes the window if
## that tab is the one open.
func toggle_window(tab: String) -> void:
	if _window.is_showing(tab):
		_window.close()
	else:
		open_window(tab, _character.cell)


func open_window(tab: String, cell: Vector2i) -> void:
	# Looking at oneself counts for the tutorial.
	if tab == "body":
		_character.note("looked_body")
	hide_actions()
	# A question waiting (Continue / Stop) hides while the window is open.
	if _choices and _choices.visible and _event.visible:
		_event.hide()
		_question_hidden = true
		_acted = false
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
	_walk.visible = options.any(func(o: Dictionary) -> bool: return o.id == WALK)
	_back.hide()
	_fill_menu(options.filter(func(o: Dictionary) -> bool: return o.id != WALK), false)
	_place_menu(above, below)


## A category's options as a second level of the menu, with Back to the hex's menu.
func _show_group(group: Dictionary) -> void:
	_menu_title.text = group.label
	_walk.hide()
	_back.show()
	_fill_menu(group.options, true)
	_place_menu(_menu_args[3], _menu_args[4])


## The action buttons of the menu: name (or the name inside a category), corner numbers,
## dimmed with a hint card when they can't be done, × for doing several times.
func _fill_menu(options: Array, in_group: bool) -> void:
	for child in _menu_list.get_children():
		_menu_list.remove_child(child)
		child.queue_free()
	_menu_list.visible = not options.is_empty()
	var fit := clampi(int(get_viewport().get_visible_rect().size.x / px(MENU_BUTTON_DP)), 2, 4)
	_menu_list.columns = mini(fit, maxi(1, options.size()))
	for option: Dictionary in options:
		var button := Button.new()
		button.text = option.get("option_label", option.label) if in_group else option.label
		button.icon = icon(option.tool)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(button)
		var needs: Array = option.get("needs", [])
		corner_counts(button, needs)
		var id: String = option.id
		if option.has("options"):
			button.pressed.connect(func() -> void: _show_group(option))
			_menu_list.add_child(button)
			continue
		if not option.enabled:
			# Dimmed, and tapping it tells what it needs.
			inactive_look(button)
			var label: String = option.label
			button.pressed.connect(func() -> void: show_hint(label, needs))
			_menu_list.add_child(button)
			continue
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


## The menu turns into a counter for how many times to do an action.
func _show_count(id: String, label: String, most: int, start := -1, gain := {}) -> void:
	for child in _menu_list.get_children():
		_menu_list.remove_child(child)
		child.queue_free()
	_menu_title.hide()
	_walk.hide()
	_back.hide()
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
	var side: int = %Middle.get_theme_constant("margin_left")
	var screen_width := get_viewport().get_visible_rect().size.x
	_menu.size = Vector2(screen_width - 2 * side, 0)
	_menu.reset_size()
	_menu.size.x = screen_width - 2 * side
	var height := _menu.get_combined_minimum_size().y
	var gap := 4.0 * _dp
	var top_limit: float = $Margin/Layout/TopZone/Info.get_global_rect().position.y
	var bottom_limit: float = $Margin/Layout/BottomZone/BottomBox/Bottom.get_global_rect().position.y - gap
	var y := above.y - gap - height
	if y < top_limit:
		y = minf(below.y + gap, bottom_limit - height)
	_menu.position = Vector2(side, y).round()


func _paper_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme = paper_theme
	panel.add_theme_stylebox_override("panel", panel_style())
	return panel


## Placing a building: the rest of the interface hides; the top shows what it needs, the bottom
## Build / Cancel with its name and full description.
func show_build_mode(id: String) -> void:
	hide_actions()
	close_settings()
	if _window.visible:
		_window.close()
	_margin.hide()
	var def := Data.action(id)
	for child in _build_bottom.get_children():
		_build_bottom.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", px(6))
	_build_bottom.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", px(8))
	box.add_child(row)
	_build_ok = Button.new()
	_build_ok.text = "Build"
	_style_button(_build_ok)
	_build_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_ok.pressed.connect(build_confirmed.emit)
	row.add_child(_build_ok)
	var cancel := Button.new()
	cancel.text = "Cancel"
	_style_button(cancel)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(build_cancelled.emit)
	row.add_child(cancel)
	var title := Label.new()
	title.text = def.name
	title.add_theme_font_size_override("font_size", px(16))
	title.add_theme_color_override("font_color", Palette.TITLE)
	box.add_child(title)
	var text := Label.new()
	text.text = def.description
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", px(13))
	box.add_child(text)
	_build_layer.show()


## What the building needs where the blueprint stands now; Build is active when all is met.
func update_build_mode(needs: Array) -> void:
	for child in _build_top.get_children():
		_build_top.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", px(2))
	_build_top.add_child(box)
	for line in requirement_lines(needs, 13):
		box.add_child(line)
	_build_ok.disabled = needs.any(func(n: Dictionary) -> bool: return not n.ok)


func hide_build_mode() -> void:
	_build_layer.hide()
	_margin.show()


func is_building() -> bool:
	return _build_layer != null and _build_layer.visible


func hide_actions() -> void:
	_menu.hide()
	hide_hint()
	menu_closed.emit()


## Two small numbers in the top corners of a button: resources met/all (left) and conditions
## met/all (right). A side with nothing to meet shows nothing.
func corner_counts(button: Button, needs: Array) -> void:
	for side: Array in [["resource", Control.PRESET_TOP_LEFT], ["condition", Control.PRESET_TOP_RIGHT]]:
		var counts := ActionRules.count_met(needs, side[0])
		if counts[1] == 0:
			continue
		var label := Label.new()
		label.text = "%d/%d" % counts
		label.add_theme_font_size_override("font_size", px(11))
		label.add_theme_color_override("font_color", Palette.GOOD if counts[0] == counts[1] else Palette.BAD)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.set_anchors_preset(side[1])
		if side[1] == Control.PRESET_TOP_RIGHT:
			label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			label.offset_right = -px(4)
		else:
			label.offset_left = px(4)
		label.offset_top = px(1)
		button.add_child(label)


## A button for something that can't be done yet: it looks dimmed but can still be tapped.
func inactive_look(button: Button) -> void:
	var dim: StyleBox = button.get_theme_stylebox("disabled")
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, dim)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Color(Palette.INK_SOFT, 0.7))


## A small card in the middle of the screen with what something needs, green when met and red
## when not. Any tap closes it.
func show_hint(title: String, needs: Array) -> void:
	for child in _hint.get_children():
		_hint.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", px(4))
	_hint.add_child(box)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", px(16))
	heading.add_theme_color_override("font_color", Palette.TITLE)
	box.add_child(heading)
	for line in requirement_lines(needs, 13):
		box.add_child(line)
	_hint.custom_minimum_size.x = minf(get_viewport().get_visible_rect().size.x - px(48), px(300))
	_hint_layer.show()


func hide_hint() -> void:
	if _hint_layer:
		_hint_layer.hide()


## Lines for a list of requirements under "Resources" and "Conditions", each green (met) or red.
func requirement_lines(needs: Array, size_dp := 13) -> Array[Control]:
	var lines: Array[Control] = []
	for kind in ["resource", "condition"]:
		var part := needs.filter(func(n: Dictionary) -> bool: return n.kind == kind)
		if part.is_empty():
			continue
		var head := Label.new()
		head.text = "Resources" if kind == "resource" else "Conditions"
		head.add_theme_font_size_override("font_size", px(size_dp - 1))
		head.add_theme_color_override("font_color", Palette.INK_SOFT)
		lines.append(head)
		for need: Dictionary in part:
			var line := Label.new()
			line.text = ("✓ " if need.ok else "✗ ") + need.label
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_theme_font_size_override("font_size", px(size_dp))
			line.add_theme_color_override("font_color", Palette.GOOD if need.ok else Palette.BAD)
			lines.append(line)
	return lines


## A tap anywhere closes the hint card.
func _input(event: InputEvent) -> void:
	if _hint_layer and _hint_layer.visible and event is InputEventMouseButton and event.pressed:
		_hint_layer.hide()
		get_viewport().set_input_as_handled()


func is_action_menu_open() -> bool:
	return _menu.visible


## True while the action menu, the character window, settings or an event covers part of the screen.
func is_menu_open() -> bool:
	return (_hint_layer != null and _hint_layer.visible) or _menu.visible or _event.visible or _settings.visible or (_window != null and _window.visible)


## The quest steps open now, in short, under the bars.
## The first open quest step in full on the main screen: its name, what to do and its
## checklist; "+N more" when others are open too. Rebuilt only when something in it changed.
func update_quest_lines() -> void:
	var quests := _character.quests
	var steps := quests.open_steps()
	var lines: Array = []
	if not steps.is_empty():
		var quest: String = steps[0].quest
		var step: Dictionary = steps[0].step
		lines.append(["▸ " + step.name, 14, Palette.TITLE])
		if not str(step.get("thought", "")).is_empty():
			lines.append([step.thought, 13, Palette.INK])
		var parts: Array = step.get("parts", [])
		for i in parts.size():
			var done := quests.is_part_done(quest, step.id, i)
			lines.append([("✓  " if done else "○  ") + parts[i].label, 12, Palette.INK_SOFT if done else Palette.INK])
		if steps.size() > 1:
			lines.append(["+%d more" % (steps.size() - 1), 12, Palette.INK_SOFT])
	var shown := str(lines)
	if shown != _quest_shown:
		_quest_shown = shown
		for child in _quest_lines.get_children():
			_quest_lines.remove_child(child)
			child.queue_free()
		for l: Array in lines:
			var label := Label.new()
			label.text = l[0]
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_font_size_override("font_size", px(l[1]))
			label.add_theme_color_override("font_color", l[2])
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_quest_lines.add_child(label)
	_quest_scroll.visible = not steps.is_empty() and not (_window and _window.visible)


## Text on black, a page at a time; `done` runs after the last page.
func show_story(pages: Array, done := Callable()) -> void:
	hide_actions()
	if _window and _window.visible:
		_window.close()
	_story.show_pages(pages, done)


## The end of the game: the ending's pages on black, then the end screen.
func show_ending(pages: Array, title: String, days: int, numbers: Array, new_game: Callable) -> void:
	show_story(pages, func() -> void: _end.show_end(title, days, numbers, new_game))


## A plain list of cards: [{from, text}].
func show_cards(title: String, subtitle: String, cards: Array) -> void:
	hide_actions()
	_card_list.show_cards(title, subtitle, cards)


## Settings drop down under their button at the top right; the game waits while they are open.
func _toggle_settings() -> void:
	if _settings.visible:
		close_settings()
		return
	hide_actions()
	_update_controls()
	_settings_box.anchor_rect = (%Settings as Button).get_global_rect()
	_settings.show()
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
	%EventOk.show()
	_choices.hide()
	_event_action = action
	_event.show()
	GameClock.hold("event")


## Something stopped the work: the reason, then Continue or Stop (docs/design/interruptions.md).
func ask_to_go_on(title: String, text: String, on_continue: Callable, on_stop: Callable,
		labels: Array[String] = ["Continue", "Stop"]) -> void:
	hide_actions()
	if _window and _window.visible:
		_window.close()
	_event_title.text = title
	_event_text.text = text
	%EventOk.hide()
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for choice: Array in [[labels[0], on_continue], [labels[1], on_stop]]:
		var button := Button.new()
		button.text = choice[0]
		_style_button(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var act: Callable = choice[1]
		button.pressed.connect(func() -> void:
			end_question()
			act.call())
		_choices.add_child(button)
	_choices.show()
	_on_stop = on_stop
	_question_hidden = false
	_event.show()


## The question is answered, or moot: it goes away.
func end_question() -> void:
	if _choices.visible:
		_event.hide()
		_choices.hide()
	_question_hidden = false
	_on_stop = Callable()


func _note_acted() -> void:
	if _question_hidden:
		_acted = true


## Back from the inventory opened over a question: doing anything there was a Stop; just
## looking brings the question back.
func _on_window_closed() -> void:
	if not _question_hidden:
		return
	_question_hidden = false
	if _acted:
		var stop := _on_stop
		end_question()
		if stop.is_valid():
			stop.call()
	else:
		_event.show()


func _on_event_ok_pressed() -> void:
	_event.hide()
	GameClock.release("event")
	if _event_action.is_valid():
		_event_action.call()


func _process(delta: float) -> void:
	_update_clock()
	_fit_quest_panel()


## The quest panel takes its full height if the screen has room for it, else what is left.
func _fit_quest_panel() -> void:
	if not _quest_scroll or not _quest_scroll.visible:
		return
	var others := _margin.get_combined_minimum_size().y - _quest_scroll.custom_minimum_size.y
	var room := get_viewport().get_visible_rect().size.y - others
	var height := clampf(_quest_panel.get_combined_minimum_size().y, 0.0, maxf(room, 0.0))
	if not is_equal_approx(height, _quest_scroll.custom_minimum_size.y):
		_quest_scroll.custom_minimum_size.y = height


func _apply_scale(dp: float) -> void:
	_dp = dp
	var theme := _make_themes()
	_margin.theme = theme
	# The screen's edges are padding inside the top, middle and bottom parts, so the top and the
	# bottom catch taps right up to the edges.
	for zone: MarginContainer in [%TopZone, %Middle, %BottomZone]:
		for side in ["left", "right"]:
			zone.add_theme_constant_override("margin_" + side, px(12))
	%TopZone.add_theme_constant_override("margin_top", px(32))
	%BottomZone.add_theme_constant_override("margin_bottom", px(12))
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
	for button: Button in [%CharacterButton, %InventoryButton, %MakeButton, %Wait, %EventOk, %Settings, _model, _pause, %Restart]:
		_style_button(button)
	# The bottom bar: text only, the three buttons sharing the width.
	for button: Button in [%CharacterButton, %InventoryButton, %MakeButton]:
		button.custom_minimum_size.x = 0
	# Settings: just a cog.
	var settings: Button = %Settings
	settings.text = ""
	settings.icon = vector_icon(COG_SVG, 24.0)
	settings.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings.tooltip_text = "Settings"
	# The clock keeps its whole width; the tech line next to it takes the rest (and trims).
	_clock.size_flags_horizontal = Control.SIZE_FILL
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
	# Thirst shows among the condition icons; the row changes when it comes or goes.
	if body.thirst().is_empty() == _thirst_icon:
		_thirst_icon = not body.thirst().is_empty()
		_update_condition_icons()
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
	if not _character.body.thirst().is_empty():
		icons.append("drink")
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
	if Weather.storm:
		text += "   ·   Storm"
	elif Weather.raining:
		text += "   ·   Rain"
	elif Weather.storm_warning:
		text += "   ·   Wind"
	# Long actions run faster: how much faster than the calm base speed.
	var speed := GameClock.speed()
	if speed >= 1.5:
		text += "   »%d×" % roundi(speed)
	elif GameClock.model == GameClock.Model.REAL_TIME and (GameClock.paused or GameClock.is_held()):
		text += "   paused"
	_clock.text = text


## Without a watch, only the sun tells the time.
func _part_of_day() -> String:
	var hour := GameClock.hour()
	for part: Array in PARTS_OF_DAY:
		if hour < part[0]:
			return part[1]
	return PARTS_OF_DAY[-1][1]


func _update_debug() -> void:
	if _tech:
		_tech.text = "hex %d,%d · %d FPS · v%s" % [
			_hex.x, _hex.y, Engine.get_frames_per_second(),
			ProjectSettings.get_setting("application/config/version")]
	# Errors show here in red, so they can be read on a phone without a computer.
	var errors := Errors.last()
	_debug.text = "\n".join(errors)
	_debug.visible = not errors.is_empty() and not (_window and _window.visible)
	_debug.add_theme_color_override("font_color", Palette.BAD.lightened(0.4))
	_debug.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The checklist follows what is done (parts don't send signals).
	if _quest_lines:
		update_quest_lines()


func _update_controls() -> void:
	var real_time := GameClock.model == GameClock.Model.REAL_TIME
	_model.text = "Time: real-time" if real_time else "Time: action-time"
	_pause.visible = real_time
	_pause.text = "Resume" if GameClock.paused else "Pause"
	if _tutorial_button:
		# Only once the tutorial has been seen.
		_tutorial_button.visible = bool(Prefs.get_value("tutorial_seen", false))


func _on_model_pressed() -> void:
	var real_time := GameClock.model == GameClock.Model.REAL_TIME
	GameClock.model = GameClock.Model.ACTION_TIME if real_time else GameClock.Model.REAL_TIME
	GameClock.paused = false
	_update_controls()


func _on_pause_pressed() -> void:
	GameClock.paused = not GameClock.paused
	_update_controls()
