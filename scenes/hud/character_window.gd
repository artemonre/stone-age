class_name CharacterWindow
extends PanelContainer
## The character window: a Body tab (worn items, injuries, conditions) and an Inventory tab
## (hands, pockets, bag, dragged, plus what is kept where the character is).
## Built in code; rebuilt when something changes. See docs/design/inventory.md.

signal closed
## A timed item action (eating, drinking...) for the character to perform.
signal task_requested(task: Dictionary)
## Build was chosen on a building's card: placing it on the map comes next.
signal build_requested(id: String)

const WEAR_LEFT := ["head", "body", "layer", "shoulder"]
const WEAR_RIGHT := ["wrist", "legs", "feet"]
const WEAR_NAMES := {head = "Head", body = "Body", layer = "Over body", legs = "Legs", feet = "Feet", wrist = "Wrist", shoulder = "Shoulder"}
const ROW_NAMES := {hands = "Hands", pockets = "Pockets", bag = "Bag", dragged = "Dragged"}
const REBUILD_EVERY := 0.25
## Item cells, in dp: a normal cell, a pocket (smaller) and the gap between cells.
const CELL_DP := 56
const POCKET_DP := 42
const CELL_GAP_DP := 8
## Item actions that ask how many first (more than one in the stack).
const AMOUNT_ACTIONS := ["take", "put_in", "drop"]
## Item actions that can be done several times in a row.
const REPEATABLE := ["wrap_blanket", "eat", "drink_item", "open_coconut", "tear_strips", "knap_stone", "twist_rope", "make_wraps", "weave_sandals"]
const DEBUG_CONDITIONS := ["wound", "deep_wound", "infection", "fracture_arm", "fracture_leg", "stomach", "poisoned"]

var _hud: Hud
var _character: Character
var _world: World
var _tab := "body"
## The hex whose stored items are shown (the crate, a pile).
var _cell := Vector2i.ZERO
## The item whose actions are shown. Choosing another item, or none, always starts again from
## the list of actions: a half-done split or counter is forgotten.
var _selected := {}:
	set(value):
		_selected = value
		_split_for = null
		_count_for = {}
var _dirty := true
var _since_rebuild := 0.0
var _content: VBoxContainer
var _tab_buttons := {}
## The item actions pop up next to the selected item: this panel, and the cell it belongs to.
var _popup: PanelContainer
## Lays the pop-up out next to the selected item, over the scrolling content.
var _popup_box: AnchorBox
var _scroll: ScrollContainer
var _anchor: Button
var _paused: Label
## An item action or crafting started from the window is under way: the window stays open and the clock
## runs until the character is done, then holds again.
var _working := false
## The character window's tabs, and the title each shows.
const TABS := ["body", "inventory", "make", "codex", "quests"]
## Short names on the tab buttons, so five fit on a narrow phone.
const TAB_NAMES := {body = "Body", inventory = "Items", make = "Make", codex = "Codex", quests = "Quests"}
const TAB_TITLES := {body = "Character", inventory = "Inventory", make = "Make", codex = "Codex", quests = "Quests"}
var _tab_row: HBoxContainer

## The codex entry shown open (its texts below its name).
var _codex_open := ""
## The codex entries on screen: {id: {id, button, title, details, e}}.
var _codex_entries := {}
## The stack being split (the split counter shows in the pop-up instead of the actions), and
## how many go to the second stack.
var _split_for = null
var _split_count := 1
## The item action being counted in the pop-up: {id, label, most}; empty when none.
var _count_for := {}
## The recipe whose Make counter is open.
var _make_count := ""
## The building whose card is open in the Build window ("" for the grid).
var _build_open := ""
var _build_title: Label
## The storage window's lower part: Put all / Take all (_footer_top), then what the character
## carries (_footer), scrolling inside its frame.
var _footer_box: VBoxContainer
var _footer_top: VBoxContainer
var _footer: VBoxContainer
## The frame around the scrolling content: an outlined section in the storage window, nothing
## in the other tabs.
var _main_frame: PanelContainer
## The condition in the Body tab whose care actions are shown ("hunger", "thirst", "c0"...).
var _care_open := ""
## Where a press on a condition started (a swipe doesn't open it).
var _care_press := Vector2.ZERO


func setup(hud: Hud, character: Character, world: World) -> void:
	_hud = hud
	_character = character
	_world = world
	# The HUD puts the window in its layout, between the health bar and the message log.
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", hud.panel_style())
	theme = hud.paper_theme

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", hud.px(8))
	add_child(root)
	# The title row: the window's name, "Paused", and Close as an icon.
	var header := HBoxContainer.new()
	root.add_child(header)
	# The tabs on a row of their own, sharing its width.
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", hud.px(2))
	root.add_child(_tab_row)
	for tab in TABS:
		var button := _button(TAB_NAMES[tab], "")
		button.autowrap_mode = TextServer.AUTOWRAP_OFF
		# Tabs share the row's width, each at least as wide as its (short) name.
		button.custom_minimum_size.x = 0
		button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		button.add_theme_font_size_override("font_size", hud.px(12))
		button.theme_type_variation = "TabButton"
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.pressed.connect(func() -> void: _show_tab(tab))
		_tab_row.add_child(button)
		_tab_buttons[tab] = button
	_build_title = _title("Build")
	_build_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_build_title)
	# The window covers the clock, so it says here that the game waits.
	_paused = _label("Paused", 13)
	_paused.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_paused.add_theme_color_override("font_color", Palette.TITLE)
	_paused.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_paused)
	var close_button := Button.new()
	close_button.icon = hud.vector_icon(Hud.CLOSE_SVG, 20.0)
	close_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.tooltip_text = "Close"
	close_button.custom_minimum_size = Vector2(hud.px(44), hud.px(44))
	close_button.pressed.connect(close)
	header.add_child(close_button)

	# The scrolling content, with the item pop-up laid over it, in its frame.
	_main_frame = PanelContainer.new()
	_main_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_main_frame)
	var stack := MarginContainer.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_frame.add_child(stack)
	# Below it in the storage window: the buttons, and what the character carries in a frame of
	# its own, so both the storage and the inventory are always in view. The two frames share
	# the window's height and stay still; what is inside them scrolls.
	_footer_box = VBoxContainer.new()
	_footer_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_footer_box.add_theme_constant_override("separation", hud.px(8))
	_footer_box.hide()
	root.add_child(_footer_box)
	_footer_top = VBoxContainer.new()
	_footer_box.add_child(_footer_top)
	var footer_frame := _section()
	footer_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_footer_box.add_child(footer_frame)
	var footer_scroll := ScrollContainer.new()
	footer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	footer_frame.add_child(footer_scroll)
	_footer = VBoxContainer.new()
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer.add_theme_constant_override("separation", hud.px(8))
	footer_scroll.add_child(_footer)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", hud.px(8))
	scroll.add_child(_content)
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _place_popup())
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_content.gui_input.connect(_on_background_input)

	_popup_box = AnchorBox.new()
	_popup_box.gap = hud.px(4)
	stack.add_child(_popup_box)
	_popup = PanelContainer.new()
	_popup.custom_minimum_size.x = hud.px(200)
	var style := hud.panel_style()
	style.bg_color = Palette.PAPER_HOVER
	style.set_border_width_all(hud.px(1))
	style.border_color = Palette.TITLE
	_popup.add_theme_stylebox_override("panel", style)
	_popup.hide()
	_popup_box.add_child(_popup)

	character.stats_changed.connect(func() -> void: _dirty = true)
	world.storage_changed.connect(func() -> void: _dirty = true)
	hide()


## The tab shown last time, to reopen the window where the player left it.
func last_tab() -> String:
	return _tab


func is_showing(tab: String) -> bool:
	return visible and _tab == tab


func open(tab: String, cell: Vector2i) -> void:
	_cell = cell
	_build_open = ""
	_selected = {}
	show()
	GameClock.hold("window")
	if tab in TABS:
		_character.note("opened_character")
	_show_tab(tab)


## Opens the codex at an entry (tapping a message about something new).
func open_codex(id: String) -> void:
	_codex_open = id
	open("codex", _character.cell)


func close() -> void:
	_popup.hide()
	hide()
	_working = false
	GameClock.release("window")
	closed.emit()


func _process(delta: float) -> void:
	_pick_up_held()
	# The finger left the hovered cell for somewhere nothing can be dropped: back to normal.
	if _hover_cell and is_instance_valid(_hover_cell) and get_viewport().gui_is_dragging() 			and not _hover_cell.get_global_rect().has_point(_finger):
		_paint_cell(_hover_cell, false)
		_hover_cell = null
	_glide(delta)
	if visible:
		_working = _working and _character.is_busy()
		if _working:
			GameClock.release("window")
		else:
			GameClock.hold("window")
	_paused.visible = GameClock.model == GameClock.Model.REAL_TIME and not _working
	_since_rebuild += delta
	if visible and _dirty and _since_rebuild >= REBUILD_EVERY:
		_rebuild()


func _show_tab(tab: String) -> void:
	_tab = tab
	if tab == "quests":
		_character.note("opened_quests")
	_selected = {}
	_popup.hide()
	for t: String in _tab_buttons:
		_tab_buttons[t].button_pressed = t == tab
	# The Build and storage windows are windows of their own: no tabs.
	_tab_row.visible = tab not in ["build", "storage"]
	if tab in TABS:
		_build_title.text = TAB_TITLES[tab]
	elif tab == "build":
		_build_title.text = "Build"
	elif tab == "storage":
		var obj := _world.object_at(_cell)
		_build_title.text = _world.describe(_cell) if obj and obj.storage else "Pile"
	_rebuild()


func _rebuild() -> void:
	_dirty = false
	_since_rebuild = 0.0
	if not _selected.is_empty() and not _selection_valid():
		_selected = {}
	for box: Container in [_content, _footer_top, _footer]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_footer_box.visible = _tab == "storage"
	if _tab == "storage":
		_main_frame.add_theme_stylebox_override("panel", _section_style())
	else:
		_main_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_anchor = null
	_drop_targets.clear()
	_codex_entries.clear()
	_fits.clear()
	_hover_cell = null
	match _tab:
		"body":
			_build_body()
		"inventory":
			_build_inventory()
		"make":
			_build_make()
		"codex":
			_build_codex()
		"quests":
			_build_quests()
		"build":
			_build_buildings()
		"storage":
			_build_storage_window()
	_update_popup.call_deferred()


# --- Body tab -----------------------------------------------------------------

func _build_body() -> void:
	var body := _character.body
	var mode := _button("X-man mode: %s" % ("on" if body.immortal else "off"), "")
	mode.autowrap_mode = TextServer.AUTOWRAP_OFF
	mode.pressed.connect(func() -> void:
		body.immortal = not body.immortal
		_character.stats_changed.emit())
	_content.add_child(mode)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _hud.px(12))
	_content.add_child(row)
	row.add_child(_wear_column(WEAR_LEFT))
	var figure := BodyFigure.new()
	# The figure takes what the two columns of worn things leave, in whole pixels.
	var room := size.x - _hud.px(16) - 2 * (_cell_size("pocket" if _narrow() else "normal").x + _hud.px(12)) - _hud.px(24)
	figure.pixel_scale = clampi(floori(minf(room / 20.0, _hud.px(150) / 40.0)), 2, 12)
	figure.conditions = _character.body.conditions
	row.add_child(figure)
	row.add_child(_wear_column(WEAR_RIGHT))

	var health := "Immortal" if body.immortal else "Health %d" % roundi(body.health)
	var state := _label("%s   ·   Feeling %s" % [health, body.temperature_name()])
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(state)
	_content.add_child(_title("Conditions"))
	var stage := body.hunger()
	var thirst := body.thirst()
	if not thirst.is_empty():
		_care_row(_need_row("drink", thirst.name, thirst.hint), "thirst", {type = "thirst"})
	if stage != Body.Hunger.FED:
		var hunger: Dictionary = Body.HUNGER[stage]
		_care_row(_need_row("food", hunger.name, hunger.hint), "hunger", {type = "hunger"})
	if body.conditions.is_empty() and stage == Body.Hunger.FED and thirst.is_empty():
		_content.add_child(_label("No injuries or illness."))
	for i in body.conditions.size():
		_care_row(_condition_row(body.conditions[i]), "c%d" % i, body.conditions[i])

	if not OS.is_debug_build():
		return
	_content.add_child(_title("Debug"))
	# As many buttons per row as fit.
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", _hud.px(4))
	grid.add_theme_constant_override("v_separation", _hud.px(4))
	_content.add_child(grid)
	for type: String in DEBUG_CONDITIONS:
		var button := _button("+ " + Data.conditions[type].name, "")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: body.add_condition(type))
		grid.add_child(button)
	var extras := {
		"Raw fish": func() -> void: _give("raw_fish"),
		"4 stones": func() -> void: _give("stones", 4),
		"4 logs": func() -> void: _give("logs", 4),
		"2 rope": func() -> void: _give("rope", 2),
		"8 leaves": func() -> void: _give("leaves", 8),
		"4 firewood": func() -> void: _give("firewood", 4),
		"4 coconuts": func() -> void: _give("coconut", 4),
		"Sharp stone": func() -> void: _give("sharp_stone"),
		"Rain on/off": func() -> void: Weather.set_raining(not Weather.raining),
		"Storm now": func() -> void: Weather.start_storm_warning(),
		# A day later, the body and the island untouched.
		"Day +1": func() -> void: GameClock.minutes += GameClock.MINUTES_PER_DAY,
	}
	extras.merge(_world.debug_tools)
	for text: String in extras:
		var button := _button(text, "")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(extras[text])
		grid.add_child(button)


## A row for hunger or thirst: icon, name, hint.
func _need_row(icon_name: String, title: String, hint_text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _hud.px(8))
	var icon := TextureRect.new()
	icon.texture = _hud.icon(icon_name, 24.0, 0.0)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(_label(title))
	var hint := _label(hint_text, 12)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(hint)
	row.add_child(text)
	return row


## Adds a condition row; tapping it shows what helps (Clean, Bandage, Splint, Eat, Drink) right
## under it. A condition nothing can be done about doesn't open.
func _care_row(row: Control, key: String, c: Dictionary) -> void:
	_content.add_child(row)
	var options := _world.rules.care_options(_character, c)
	if options.is_empty():
		return
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	for child in row.find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
			return
		if event.pressed:
			_care_press = event.global_position
		elif event.global_position.distance_to(_care_press) < _hud.px(10):
			_care_open = "" if _care_open == key else key
			_rebuild())
	if _care_open != key:
		return
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", _hud.px(8))
	buttons.add_theme_constant_override("v_separation", _hud.px(8))
	_content.add_child(buttons)
	for id in options:
		var label := _world.rules.care_label(id)
		var needs := _world.rules.care_requirements(_character, id)
		var button := _button(label, "")
		button.custom_minimum_size.x = _hud.px(110)
		_hud.corner_counts(button, needs)
		if needs.any(func(n: Dictionary) -> bool: return not n.ok):
			_hud.inactive_look(button)
			button.pressed.connect(func() -> void: _hud.show_hint(label, needs))
		else:
			button.pressed.connect(func() -> void: _care(id))
		buttons.add_child(button)


func _care(id: String) -> void:
	var task := _world.rules.care_task(_character, id)
	if task.is_empty():
		_rebuild()
		return
	_care_open = ""
	task_requested.emit(task)
	_working = true
	_rebuild()


func _wear_column(slots: Array) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	for slot: String in slots:
		var s = _character.inventory.worn.get(slot)
		var sel := {where = "worn", slot = slot, stack = s}
		# On a narrow window the worn things get the smaller cells, to leave room for the figure.
		var button := _slot_button(s, sel, true, {}, "pocket" if _narrow() else "normal")
		var box := VBoxContainer.new()
		box.add_child(button)
		var caption := _label(WEAR_NAMES[slot], 11)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(caption)
		column.add_child(box)
	return column


func _condition_row(c: Dictionary) -> Control:
	var def: Dictionary = Data.conditions[c.type]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _hud.px(8))
	var icon := TextureRect.new()
	icon.texture = _hud.icon(def.icon, 24.0, 0.0)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := "%s   ·   %s" % [def.name, Body.severity_name(c.severity)]
	if not c.location.is_empty():
		title = "%s   ·   %s   ·   %s" % [def.name, c.location, Body.severity_name(c.severity)]
	text.add_child(_label(title))
	var trend := _label(Body.trend_text(c), 12)
	trend.add_theme_color_override("font_color", Palette.GOOD if float(c.get("rate", 0.0)) < 0.0 else Palette.BAD)
	text.add_child(trend)
	var status := []
	if c.type in ["wound", "deep_wound"]:
		status.append("cleaned" if c.cleaned else "not cleaned")
		status.append("bandaged" if c.bandaged else "not bandaged")
	elif c.type in Body.FRACTURES:
		status.append("splinted" if c.bandaged else "not splinted")
	var hint: String = def.hint
	if not status.is_empty():
		hint = ", ".join(status).capitalize().left(1) + ", ".join(status).substr(1) + ". " + hint
	var hint_label := _label(hint, 12)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(hint_label)
	row.add_child(text)
	return row


# --- Inventory tab --------------------------------------------------------------

func _build_inventory() -> void:
	_build_carried(false)
	_build_storages_here()


## What the character carries, row by row. Compact (in the storage window): only the hands are
## named, the other rows are just their cells.
func _build_carried(compact: bool) -> void:
	var inv := _character.inventory
	for row: String in Inventory.ROWS:
		var list: Array = inv.slots[row]
		if list.is_empty():
			continue
		if not compact or row == "hands":
			_content.add_child(_title(ROW_NAMES[row]))
		# Rows wrap onto more lines on narrow screens (a basket has 6 slots).
		var line := _cell_grid()
		var kind: String = {pockets = "pocket", dragged = "wide"}.get(row, "normal")
		for i in list.size():
			var s = list[i]
			var target := {row = row, index = i}
			if row == "hands" and i >= inv.usable_hands():
				var blocked := _slot_button(null, {})
				blocked.disabled = true
				blocked.text = "broken"
				line.add_child(blocked)
			elif s is String:
				continue # the second hand of an armful: drawn as part of the wide cell
			else:
				var both: bool = row == "hands" and list[1] is String
				line.add_child(_slot_button(s, {where = "carried", row = row, index = i, stack = s, cell = _cell}, true, target, "wide" if both else kind))


## The Inventory tab also shows what is kept where the character is.
func _build_storages_here() -> void:
	var places: Array[Vector2i] = [_cell]
	if _character.cell != _cell:
		places.append(_character.cell)
	for place in places:
		# A hex can have a storage (the lean-to...) and, if it overflowed, a pile beside it.
		var obj := _world.object_at(place)
		var pile := _world.pile_at(place)
		for storage: Storage in [obj.storage if obj else null, pile.storage if pile else null]:
			if storage:
				_build_storage(place, storage, obj != null and obj.storage == storage)


# --- Storage window --------------------------------------------------------------------

## A storage (or a pile) opened: its cells at the top, Put all and Take all in the middle, what
## the character carries below (just cells, only the hands named).
func _build_storage_window() -> void:
	var obj := _world.object_at(_cell)
	var pile := _world.pile_at(_cell)
	var storages: Array[Storage] = []
	for storage: Storage in [obj.storage if obj else null, pile.storage if pile else null]:
		if storage:
			storages.append(storage)
	var outer := _content
	if storages.is_empty():
		_content.add_child(_label("Nothing here."))
	for storage in storages:
		var is_object := obj != null and obj.storage == storage
		# The window's title names the storage; a pile beside it gets its own name.
		_build_storage(_cell, storage, is_object, false, not is_object and storages.size() > 1)
	# The buttons and the inventory go below the storage's frame.
	_content = _footer_top

	var reach := {kind = "condition", ok = _world.is_near(_character.cell, _cell), label = "Within reach", why = "too far away"}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _hud.px(8))
	_content.add_child(row)
	for pair: Array in [["Put all", true], ["Take all", false]]:
		var label: String = pair[0]
		var putting: bool = pair[1]
		var button := _button(label, "")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nothing := not putting and storages.all(func(s: Storage) -> bool: return s.is_empty())
		if not reach.ok or storages.is_empty() or nothing:
			_hud.inactive_look(button)
			var needs := [reach] if not reach.ok else [{kind = "condition", ok = false, label = "Something to take" if not putting else "A place to put things", why = ""}]
			button.pressed.connect(func() -> void: _hud.show_hint(label, needs))
		else:
			button.pressed.connect(func() -> void:
				# Into the storage standing here (the lean-to, the crate), or onto the pile.
				if putting:
					_world.rules.put_all(_character, storages[0])
				else:
					for storage in storages:
						_world.rules.take_all(_character, storage)
				_rebuild())
		row.add_child(button)
	_content = _footer
	_build_carried(true)
	_content = outer


## A section of the window set apart by its own background.
func _section() -> PanelContainer:
	var section := PanelContainer.new()
	section.add_theme_stylebox_override("panel", _section_style())
	return section


func _section_style() -> StyleBox:
	var style := _hud.panel_style()
	style.bg_color = Palette.PAPER_DEEP
	style.set_border_width_all(_hud.px(1))
	style.set_content_margin_all(_hud.px(8))
	return style


func _build_storage(place: Vector2i, storage: Storage, is_object: bool, pick_up_button := true, titled := true) -> void:
	var name := _world.describe(place) if is_object else "On the ground"
	if storage.limits.is_empty():
		# The ground has no limits: just what lies there.
		var heading := HBoxContainer.new()
		_content.add_child(heading)
		var title := _title(name if not storage.is_empty() else name + "  (nothing)")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.visible = titled
		heading.add_child(title)
		if not storage.is_empty() and pick_up_button:
			heading.add_child(_pick_up_all(place))
		var grid := _cell_grid()
		var into := {storage = storage, cell = place}
		for i in storage.stacks.size():
			var s := storage.stacks[i]
			var wide := Storage.size_class(s.id) == "big"
			grid.add_child(_slot_button(s, _storage_sel(storage, i, place), true, into, "wide" if wide else "normal"))
		# An empty cell to drop things onto the ground.
		grid.add_child(_slot_button(null, {}, true, into))
		return
	if titled:
		_content.add_child(_title(name))
	var big := int(storage.limits.get("big", 0))
	if big > 0:
		_storage_cells("Big", storage, place, "big", big)
	_storage_cells("Small and medium", storage, place, "items", int(storage.limits.get("items", 0)))
	_storage_cells("Tiny", storage, place, "", -1)


## Picks up everything from the pile that fits (as the hex menu's Pick up did).
func _pick_up_all(place: Vector2i) -> Button:
	var needs := [{kind = "condition", ok = _world.is_near(_character.cell, place), label = "Within reach", why = "too far away"}]
	needs.append_array(_world.rules.requirements(_character, "pick_up", place))
	var button := _button("Pick up all", "")
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	# Its whole name always shows: the title beside it gives way instead.
	button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if needs.any(func(n: Dictionary) -> bool: return not n.ok):
		_hud.inactive_look(button)
		button.pressed.connect(func() -> void: _hud.show_hint("Pick up all", needs))
	else:
		button.pressed.connect(func() -> void:
			task_requested.emit(_world.rules.make_task("pick_up", place))
			_working = true
			_rebuild())
	return button


## One row of storage cells for a size class: one cell per stack, empty cells for the free
## space. Tiny things (capacity -1) have no limit: one cell per stack plus an empty one.
func _storage_cells(label: String, storage: Storage, place: Vector2i, kind: String, capacity: int) -> void:
	_content.add_child(_label(label, 12))
	var grid := _cell_grid()
	var filled := 0
	var into := {storage = storage, cell = place}
	# Cells for big things are twice as wide.
	var look := "wide" if kind == "big" else "normal"
	for i in storage.stacks.size():
		var s := storage.stacks[i]
		if Storage.size_class(s.id) == kind:
			grid.add_child(_slot_button(s, _storage_sel(storage, i, place), true, into, look))
			filled += 1
	var free := 1 if capacity < 0 else capacity - filled
	for k in free:
		grid.add_child(_slot_button(null, {}, true, into, look))


func _storage_sel(storage: Storage, index: int, place: Vector2i) -> Dictionary:
	return {where = "storage", index = index, stack = storage.stacks[index], cell = place, storage = storage}


## A grid of cells as wide as the window allows.
## Cells flow into rows as wide as the window allows (wide cells take the room of two).
func _cell_grid() -> HFlowContainer:
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", _hud.px(CELL_GAP_DP))
	grid.add_theme_constant_override("v_separation", _hud.px(CELL_GAP_DP))
	_content.add_child(grid)
	return grid


## A window narrower than this many dp gets compact layouts (smaller cells for worn things).
const NARROW_DP := 330


func _narrow() -> bool:
	return size.x < _hud.px(NARROW_DP)


## Cell sizes show what fits: pockets are small cells, big things get wide ones.
func _cell_size(kind: String) -> Vector2:
	var side := _hud.px(CELL_DP)
	match kind:
		"pocket":
			return Vector2(_hud.px(POCKET_DP), _hud.px(POCKET_DP))
		"wide":
			return Vector2(side * 2 + _hud.px(CELL_GAP_DP), side)
	return Vector2(side, side)


# --- Codex tab ----------------------------------------------------------------------

const STATE_LABELS := {Knowledge.State.IDEA: "idea", Knowledge.State.THEORY: "known", Knowledge.State.MADE: "made"}


## Technologies by topic (ideas, known, made), then the island's nature as observed.
func _build_codex() -> void:
	# The days on the island, as tally marks; a tap says it plainly.
	var days := GameClock.day()
	var tally := TallyMarks.new()
	tally.setup(_hud, days)
	_content.add_child(tally)
	var k := _character.knowledge
	var any := false
	for topic: String in Data.codex.topics:
		var entries := []
		if topic == "stories":
			for id: String in Data.codex.stories:
				if k.stories.has(id):
					var e: Dictionary = Data.codex.stories[id]
					entries.append({id = id, name = e.name, state = "", texts = [e.text], reality = ""})
		elif topic == "island":
			for id: String in Data.codex.island:
				if k.seen.has(id):
					var e: Dictionary = Data.codex.island[id]
					entries.append({id = id, name = e.name, state = "", texts = [e.text], reality = e.reality})
		else:
			for id: String in Data.discoveries:
				var d := Data.discovery(id)
				var state := k.state(id)
				if d.get("topic") != topic or state < Knowledge.State.IDEA:
					continue
				var texts: Array = [d.idea]
				if state >= Knowledge.State.THEORY:
					texts.append(d.how)
				var reality: String = d.get("reality", "") if state == Knowledge.State.MADE else ""
				entries.append({id = id, name = d.name, state = STATE_LABELS[state], texts = texts, reality = reality})
		if entries.is_empty():
			continue
		any = true
		_content.add_child(_title(Data.codex.topics[topic]))
		for e: Dictionary in entries:
			_codex_entry(e)
	if not any:
		_content.add_child(_label("Nothing yet."))
	var hint := _label("Observe things around you to learn about the island.", 12)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Palette.INK_SOFT)
	_content.add_child(hint)


# --- Quests tab -----------------------------------------------------------------

## The quests going on: the steps open now (name, thought, hint, parts), then the steps done;
## the quests done at the end. Steps not open yet stay hidden.
func _build_quests() -> void:
	var quests := _character.quests
	if quests.active.is_empty() and quests.done.is_empty():
		_content.add_child(_label("Nothing to do but survive."))
		return
	for quest: String in quests.active:
		var q: Dictionary = Data.quests[quest]
		_content.add_child(_title(q.name))
		for step: Dictionary in q.steps:
			if not quests.is_step_open(quest, step):
				continue
			var card := _section()
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", _hud.px(4))
			card.add_child(box)
			box.add_child(_label(step.name, 15))
			var thought := _label(step.get("thought", ""), 13)
			thought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(thought)
			if step.get("status", "") == "raft_supplies" and not _world.raft_supplies_text().is_empty():
				var status := _label(_world.raft_supplies_text(), 13)
				status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				box.add_child(status)
			var hint := _label(step.get("hint", ""), 12)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.add_theme_color_override("font_color", Palette.INK_SOFT)
			hint.visible = not hint.text.is_empty()
			box.add_child(hint)
			var parts: Array = step.get("parts", [])
			for i in parts.size():
				var part := _label(("✓  " if quests.is_part_done(quest, step.id, i) else "○  ") + parts[i].label, 13)
				box.add_child(part)
			_content.add_child(card)
		var finished: Array = q.steps.filter(func(s: Dictionary) -> bool: return quests.is_step_done(quest, s.id))
		for step: Dictionary in finished:
			var line := _label("✓  " + step.name, 13)
			line.add_theme_color_override("font_color", Palette.INK_SOFT)
			_content.add_child(line)
	if not quests.done.is_empty():
		_content.add_child(_title("Done"))
		for quest: String in quests.done:
			var line := _label("✓  " + Data.quests[quest].name, 13)
			line.add_theme_color_override("font_color", Palette.INK_SOFT)
			_content.add_child(line)


## An entry's name; tapping it shows or hides its texts in place (no rebuild, so it opens at
## once). One entry is open at a time.
func _codex_entry(e: Dictionary) -> void:
	var title: String = e.name if e.state.is_empty() else "%s   ·   %s" % [e.name, e.state]
	var button := _button("▸ " + title, "")
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(button)
	var entry := {id = e.id, button = button, title = title, details = null, e = e}
	_codex_entries[e.id] = entry
	button.pressed.connect(func() -> void: _toggle_codex(e.id))
	if _codex_open == e.id:
		_show_codex(entry, true)


func _toggle_codex(id: String) -> void:
	var was := _codex_open
	if _codex_entries.has(was):
		_show_codex(_codex_entries[was], false)
	_codex_open = "" if was == id else id
	if not _codex_open.is_empty():
		_show_codex(_codex_entries[id], true)


func _show_codex(entry: Dictionary, open: bool) -> void:
	entry.button.text = ("▾ " if open else "▸ ") + entry.title
	if entry.details == null and open:
		entry.details = _codex_details(entry.e)
		_content.add_child(entry.details)
		_content.move_child(entry.details, entry.button.get_index() + 1)
	if entry.details != null:
		entry.details.visible = open


func _codex_details(e: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", _hud.px(6))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", _hud.px(12))
	margin.add_child(box)
	for t: String in e.texts:
		var line := _label(t, 13)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(line)
	if not e.reality.is_empty():
		var real := _label("In reality: " + e.reality, 12)
		real.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		real.add_theme_color_override("font_color", Palette.NOTE)
		box.add_child(real)
	return margin


# --- Make tab -----------------------------------------------------------------------

## Known recipes: what each makes, what it needs (ticked when it's at hand), and Make.
func _build_make() -> void:
	var rules := _world.rules
	var ids := rules.recipes(_character)
	if ids.is_empty():
		_content.add_child(_label("Nothing to make yet."))
	for id in ids:
		var def := Data.recipe(id)
		var make := def
		var action := Data.action(make.action)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", _hud.px(8))
		_content.add_child(row)
		var result: String = make.gives.keys()[0]
		row.add_child(_slot_button(Data.stack(result, int(make.gives[result])), {}))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var heading := _label("%s   ·   %s" % [def.name, _duration(float(action.get("minutes", 0)))])
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(heading)
		var ready := true
		for need: Dictionary in rules.recipe_needs(_character, id):
			var line := _label(("✓ " if need.ok else "✗ ") + need.label, 12)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_theme_color_override("font_color", Palette.GOOD if need.ok else Palette.BAD)
			text.add_child(line)
			ready = ready and need.ok
		var button := _button("Make", "")
		button.disabled = not ready
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(func() -> void: _make(id, 1))
		row.add_child(button)
		var most := rules.max_recipe(_character, id) if ready else 1
		if most > 1:
			var more := _button("×", "")
			more.custom_minimum_size = Vector2(_hud.px(30), _hud.px(44))
			more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			more.pressed.connect(func() -> void:
				_make_count = "" if _make_count == id else id
				_rebuild())
			row.add_child(more)
			if _make_count == id:
				var picker := CountPicker.new()
				picker.setup(_hud, "Make: %s" % def.name, most)
				picker.chosen.connect(func(times: int) -> void:
					_make_count = ""
					_make(id, times))
				picker.cancelled.connect(func() -> void:
					_make_count = ""
					_rebuild())
				_content.add_child(picker)


# --- Build window (docs/design/ui.md) --------------------------------------------

## Buildings as square buttons: icon, name, and resources and conditions met in the corners
## (for building where the character stands). Tapping one opens its card.
func _build_buildings() -> void:
	if not _build_open.is_empty():
		_build_card(_build_open)
		return
	var rules := _world.rules
	var ids := rules.buildings(_character)
	if ids.is_empty():
		_content.add_child(_label("Nothing to build yet."))
		return
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", _hud.px(8))
	grid.add_theme_constant_override("v_separation", _hud.px(8))
	_content.add_child(grid)
	for id in ids:
		var def := Data.action(id)
		var button := Button.new()
		button.text = def.name
		button.icon = _hud.icon(def.icon, 32.0, 4.0)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.custom_minimum_size = Vector2(_hud.px(96), _hud.px(96))
		button.add_theme_font_size_override("font_size", _hud.px(13))
		_hud.corner_counts(button, rules.requirements(_character, id, _character.next_cell()))
		button.pressed.connect(func() -> void:
			_build_open = id
			_rebuild())
		grid.add_child(button)


## A building's card: big icon, name, short description, what it needs here (green/red),
## and Build / Close.
func _build_card(id: String) -> void:
	var def := Data.action(id)
	var picture := TextureRect.new()
	picture.texture = _hud.icon(def.icon, 64.0, 0.0)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_content.add_child(picture)
	var title := _title(def.name)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)
	var summary := _label(def.summary, 13)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(summary)
	for line in _hud.requirement_lines(_world.rules.requirements(_character, id, _character.next_cell()), 13):
		_content.add_child(line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _hud.px(8))
	_content.add_child(row)
	var build := _button("Build", "")
	build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build.pressed.connect(func() -> void:
		_build_open = ""
		close()
		build_requested.emit(id))
	row.add_child(build)
	var back := _button("Close", "")
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func() -> void:
		_build_open = ""
		_rebuild())
	row.add_child(back)


func _make(id: String, times: int) -> void:
	var task := _world.rules.make_recipe_task(_character, id)
	if times > 1:
		task.repeat = times
	task_requested.emit(task)
	_working = true
	_rebuild()


func _duration(minutes: float) -> String:
	if minutes < 60.0:
		return "%d min" % roundi(minutes)
	return "%s h" % str(snappedf(minutes / 60.0, 0.5)).trim_suffix(".0")


# --- Selected item: its actions pop up next to it ------------------------------------

func _update_popup() -> void:
	if _selected.is_empty() or _anchor == null or not is_instance_valid(_anchor):
		_popup.hide()
		return
	for child in _popup.get_children():
		_popup.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", _hud.px(6))
	_popup.add_child(box)
	if is_same(_split_for, _selected.stack):
		_build_split(box)
	elif not _count_for.is_empty() and is_same(_count_for.stack, _selected.stack):
		var picker := CountPicker.new()
		var amount: bool = _count_for.get("amount", false)
		picker.setup(_hud, _count_for.label, _count_for.most, -1, {}, "OK" if amount else "Do it")
		var id: String = _count_for.id
		var sel := _selected
		picker.chosen.connect(func(n: int) -> void:
			_count_for = {}
			if amount:
				_on_item_action(id, sel, 1, n)
			else:
				_on_item_action(id, sel, n))
		picker.cancelled.connect(func() -> void:
			_count_for = {}
			_update_popup())
		box.add_child(picker)
	else:
		_build_actions(box)
	_popup.show()
	_place_popup.call_deferred()


func _build_actions(box: VBoxContainer) -> void:
	box.add_child(_title(Data.stack_name(_selected.stack)))
	var about := _label(Data.size_text(_selected.stack.id), 12)
	about.add_theme_color_override("font_color", Palette.INK_SOFT)
	box.add_child(about)
	var text := Data.description(_selected.stack.id)
	var fresh := Data.freshness(_selected.stack)
	if not fresh.is_empty():
		text = (text + "\n" + fresh).strip_edges()
	if not text.is_empty():
		var description := _label(text, 12)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size.x = mini(_hud.px(220), int(size.x) - _hud.px(64))
		box.add_child(description)
	var options := _world.rules.item_actions(_character, _selected)
	var grid := GridContainer.new()
	grid.columns = mini(3, maxi(1, options.size()))
	grid.add_theme_constant_override("h_separation", _hud.px(8))
	grid.add_theme_constant_override("v_separation", _hud.px(8))
	box.add_child(grid)
	for option: Dictionary in options:
		var button := _button(option.label, option.tool)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = option.id
		var sel := _selected
		var label: String = option.label
		var needs: Array = option.get("needs", [])
		_hud.corner_counts(button, needs)
		if not option.enabled:
			# Like the hex menu: dimmed, and tapping it tells what it needs.
			_hud.inactive_look(button)
			button.pressed.connect(func() -> void: _hud.show_hint(label, needs))
			grid.add_child(button)
			continue
		if id in AMOUNT_ACTIONS and int(sel.stack.count) > 1:
			# How many to take, put in or drop: a counter first, then OK.
			button.pressed.connect(func() -> void:
				_count_for = {id = id, label = "%s: %s" % [label, Data.item(sel.stack.id).name], most = int(sel.stack.count), stack = sel.stack, amount = true}
				_update_popup())
			grid.add_child(button)
			continue
		button.pressed.connect(func() -> void: _on_item_action(id, sel))
		var most := _world.rules.max_repeat_item(_character, id, sel) if option.enabled and id in REPEATABLE else 1
		if most <= 1:
			grid.add_child(button)
			continue
		var pair := HBoxContainer.new()
		pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_theme_constant_override("separation", _hud.px(2))
		pair.add_child(button)
		var more := _button("×", "")
		more.custom_minimum_size = Vector2(_hud.px(30), _hud.px(44))
		more.pressed.connect(func() -> void:
			_count_for = {id = id, label = label, most = most, stack = sel.stack}
			_update_popup())
		pair.add_child(more)
		grid.add_child(pair)


## Split X: [first part] [-] count [+] [second part], then Split and Cancel.
func _build_split(box: VBoxContainer) -> void:
	var s: Dictionary = _selected.stack
	var total := int(s.count)
	_split_count = clampi(_split_count, 1, total - 1)
	box.add_child(_title("Split %s" % Data.item(s.id).name))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _hud.px(6))
	box.add_child(row)
	row.add_child(_part_cell(s, total - _split_count))
	row.add_child(_part_cell(s, _split_count))
	# The counter on a row of its own under the two parts, so it fits a narrow phone.
	var counter := HBoxContainer.new()
	counter.alignment = BoxContainer.ALIGNMENT_CENTER
	counter.add_theme_constant_override("separation", _hud.px(6))
	box.add_child(counter)
	var minus := _button("-", "")
	minus.custom_minimum_size.x = _hud.px(40)
	minus.disabled = _split_count <= 1
	minus.pressed.connect(func() -> void:
		_split_count -= 1
		_update_popup())
	counter.add_child(minus)
	var count := _label(str(_split_count), 16)
	count.custom_minimum_size.x = _hud.px(28)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	counter.add_child(count)
	var plus := _button("+", "")
	plus.custom_minimum_size.x = _hud.px(40)
	plus.disabled = _split_count >= total - 1
	plus.pressed.connect(func() -> void:
		_split_count += 1
		_update_popup())
	counter.add_child(plus)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", _hud.px(8))
	box.add_child(buttons)
	var split := _button("Split", "")
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sel := _selected
	split.pressed.connect(func() -> void:
		_world.rules.split(_character, sel, _split_count)
		_split_for = null
		_selected = {}
		_rebuild())
	buttons.add_child(split)
	var cancel := _button("Cancel", "")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func() -> void:
		_split_for = null
		_update_popup())
	buttons.add_child(cancel)


## One part of the stack being split: its icon and how many.
func _part_cell(s: Dictionary, n: int) -> Button:
	var cell := _slot_button(Data.stack(s.id, n, s.data), {}, true, {}, "pocket")
	_count_label(cell, n)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cell


## Right below the selected cell, or above it when there is no room below; inside the window
## (laid out by the AnchorBox).
func _place_popup() -> void:
	if not _popup.visible or _anchor == null or not is_instance_valid(_anchor):
		return
	_popup_box.anchor_rect = _anchor.get_global_rect()


## Tapping an empty spot in the window closes the actions.
func _on_background_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _selected.is_empty():
		_selected = {}
		_rebuild()


func _on_item_action(id: String, sel: Dictionary, times := 1, amount := -1) -> void:
	if id == "split":
		_split_for = sel.stack
		_split_count = int(sel.stack.count) / 2
		_update_popup()
		return
	var task := _world.rules.item_action(_character, id, sel, amount)
	_selected = {}
	_popup.hide()
	if not task.is_empty():
		if times > 1:
			task.repeat = times
		task_requested.emit(task)
		_working = true
		_rebuild()
	else:
		_rebuild()


## The selection still points at the same item in the same place.
func _selection_valid() -> bool:
	var s: Dictionary = _selected
	match s.where:
		"carried":
			var list: Array = _character.inventory.slots[s.row]
			return s.index < list.size() and is_same(list[s.index], s.stack)
		"worn":
			return is_same(_character.inventory.worn.get(s.slot), s.stack)
		"storage":
			var storage: Storage = s.get("storage", _world.storage_at(s.cell))
			return storage != null and s.index < storage.stacks.size() and is_same(storage.stacks[s.index], s.stack)
	return false


# --- Scrolling --------------------------------------------------------------------

## Swiping scrolls the window anywhere, also over item cells and buttons: a press that moves
## more than SCROLL_SLOP before DRAG_HOLD_MS turns into a scroll, and its release isn't a tap.
const SCROLL_SLOP := 10.0
## A fling keeps scrolling after the finger lifts, slowing down by this much per second
## (exponential), and stops below FLING_STOP pixels per second.
const FLING_FRICTION := 3.5
const FLING_STOP := 20.0
## Tabs whose lists glide on after a fling (the others scroll only while the finger moves).
const FLING_TABS := ["make", "codex"]
## A finger resting this long before lifting doesn't fling.
const FLING_REST_MS := 90
var _swipe_from := Vector2.ZERO
var _swipe_last := Vector2.ZERO
## Where the finger (or the mouse) is now, from the input events.
var _finger := Vector2.ZERO
## Scrolling speed (pixels per second) while flinging, the time of the last finger move, and
## the part of a pixel not scrolled yet.
var _fling := 0.0
var _move_ms := 0
var _fling_rest := 0.0
var _swipe_down := false
var _swiping := false
var _swipe_ms := 0
## A held press gets one chance to start dragging an item; if nothing is dragged, it scrolls.
var _drag_chance := false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# On a phone Godot also turns every touch into a mouse event (Emulate Mouse From Touch),
	# for UI that only knows the mouse. Swipes read the real touch events and skip those
	# copies; on a desktop the real mouse is read.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse:
		_finger = event.position
	var press: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) 		or (event is InputEventScreenTouch and event.index == 0)
	var motion: bool = (event is InputEventMouseMotion and _swipe_down) 		or (event is InputEventScreenDrag and event.index == 0)
	if press and event.pressed:
		# A tap outside the item's pop-up (and outside its cell) closes it.
		if _popup.visible and not _popup.get_global_rect().has_point(event.position) \
				and not (_anchor and is_instance_valid(_anchor) and _anchor.get_global_rect().has_point(event.position)):
			_selected = {}
			_popup.hide()
		_swipe_down = _scroll.get_global_rect().has_point(event.position)
		_swipe_from = event.position
		_swipe_last = event.position
		_swipe_ms = Time.get_ticks_msec()
		_swiping = false
		_drag_chance = false
		_fling = 0.0 # a touch stops a fling
		_move_ms = 0
	elif press and _swipe_down:
		# The release goes on to the buttons (so they let go). A finger that moved isn't a
		# tap, however fast it moved: the pressed button forgets its press first.
		if _swiping or event.position.distance_to(_swipe_from) >= _hud.px(SCROLL_SLOP):
			_cancel_press()
		if not _swiping or Time.get_ticks_msec() - _move_ms > FLING_REST_MS or _tab not in FLING_TABS:
			_fling = 0.0
		_swipe_down = false
		_swiping = false
		_hold_button = null
	elif motion and _swipe_down and not get_viewport().gui_is_dragging():
		if not _swiping:
			if event.position.distance_to(_swipe_from) < _hud.px(SCROLL_SLOP):
				return
			if Time.get_ticks_msec() - _swipe_ms >= DRAG_HOLD_MS and not _drag_chance:
				_drag_chance = true
				return
			_swiping = true
			_hold_button = null
			_cancel_press()
		var step: float = event.position.y - _swipe_last.y
		_scroll.scroll_vertical -= int(step)
		# The finger's speed, smoothed over the last few moves, becomes the fling's speed.
		var now := Time.get_ticks_msec()
		var dt := maxf(0.001, (now - _move_ms) / 1000.0) if _move_ms > 0 else 0.016
		if step != 0.0:
			_fling = lerpf(_fling, -step / dt, 0.5)
		_move_ms = now
		_swipe_last = event.position
		get_viewport().set_input_as_handled()


## After a fling, the list glides on and slows down; it stops at either end.
func _glide(delta: float) -> void:
	if absf(_fling) < FLING_STOP or _swipe_down:
		return
	_fling_rest += _fling * delta
	var whole := int(_fling_rest)
	_fling_rest -= whole
	var before := _scroll.scroll_vertical
	_scroll.scroll_vertical += whole
	if whole != 0 and _scroll.scroll_vertical == before:
		_fling = 0.0
	_fling *= exp(-FLING_FRICTION * delta)


## A swipe started on a button: every button held down stops being pressed, so lifting the
## finger won't click it.
func _cancel_press() -> void:
	for node in find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		var mode := button.get_draw_mode()
		if mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED:
			var was := button.disabled
			button.disabled = true
			button.disabled = was


# --- Drag and drop -----------------------------------------------------------------

## A quick swipe scrolls the window; pressing a moment first picks the item up.
const DRAG_HOLD_MS := 250
var _press_ms := 0
## The item cell being held down, and what it holds (picked up after DRAG_HOLD_MS).
var _hold_button: Button
var _hold_sel := {}
## Every cell something can be dropped onto: [{button, target}], for lighting them up.
var _drop_targets := []
## While dragging: whether the dragged thing fits each cell, and the cell under the finger.
var _fits := {}
var _hover_cell: Button


func _make_draggable(button: Button, sel: Dictionary, target: Dictionary) -> void:
	if not target.is_empty():
		_drop_targets.append({button = button, target = target})
	button.button_down.connect(func() -> void:
		_press_ms = Time.get_ticks_msec()
		# Held long enough without moving, this item is picked up (see _process).
		_hold_button = button if not sel.is_empty() else null
		_hold_sel = sel)
	button.set_drag_forwarding(
		func(_at: Vector2) -> Variant:
			if sel.is_empty() or Time.get_ticks_msec() - _press_ms < DRAG_HOLD_MS:
				return null
			_hold_button = null
			button.set_drag_preview(_drag_preview(sel))
			_show_fits(sel)
			return {drag = sel},
		func(_at: Vector2, data: Variant) -> bool:
			_hover_drop(button)
			return not target.is_empty() and data is Dictionary and data.has("drag"),
		func(_at: Vector2, data: Variant) -> void:
			if not _world.rules.drag_item(_character, data.drag, target):
				_hud.show_message("It doesn't fit there.")
			_selected = {}
			_rebuild())


## A long press picks the item up right away, without waiting for the finger to move.
func _pick_up_held() -> void:
	if _hold_button == null or not is_instance_valid(_hold_button) or not _swipe_down or _swiping:
		return
	if Time.get_ticks_msec() - _press_ms < DRAG_HOLD_MS or get_viewport().gui_is_dragging():
		return
	var button := _hold_button
	_hold_button = null
	_cancel_press()
	Input.vibrate_handheld(30)
	_show_fits(_hold_sel)
	button.force_drag({drag = _hold_sel}, _drag_preview(_hold_sel))


## The dragged item floats in a frame above the finger, so it stays visible.
func _drag_preview(sel: Dictionary) -> Control:
	var side := _hud.px(56)
	var frame := PanelContainer.new()
	var style := _hud.panel_style()
	style.set_border_width_all(_hud.px(2))
	style.border_color = Palette.TITLE
	frame.add_theme_stylebox_override("panel", style)
	frame.custom_minimum_size = Vector2(side, side)
	frame.position = Vector2(-side / 2.0, -side - _hud.px(40))
	var picture := TextureRect.new()
	picture.texture = _hud.icon(Data.item(sel.stack.id).icon, 28.0, 0.0)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	frame.add_child(picture)
	var preview := Control.new()
	preview.add_child(frame)
	return preview


## While dragging: the cells it fits into glow, the others fade.
func _show_fits(sel: Dictionary) -> void:
	_fits.clear()
	_hover_cell = null
	for t: Dictionary in _drop_targets:
		var button: Button = t.button
		if is_instance_valid(button):
			_fits[button] = _world.rules.can_drop(_character, sel, t.target)
			_paint_cell(button, false)


## The cell under the finger while dragging stands out: a strong edge where it fits, a red one
## where it doesn't.
func _hover_drop(button: Button) -> void:
	if button == _hover_cell or not _fits.has(button):
		return
	if _hover_cell and is_instance_valid(_hover_cell):
		_paint_cell(_hover_cell, false)
	_hover_cell = button
	_paint_cell(button, true)


func _paint_cell(button: Button, hovered: bool) -> void:
	var fits: bool = _fits.get(button, false)
	if not fits and not hovered:
		button.modulate.a = 0.4
		for state in ["normal", "disabled", "hover"]:
			button.remove_theme_stylebox_override(state)
		return
	button.modulate.a = 1.0
	var look := StyleBoxFlat.new()
	look.set_corner_radius_all(_hud.px(6))
	if fits:
		look.bg_color = Palette.FITS.lightened(0.25) if hovered else Palette.FITS
		look.border_color = Palette.GOOD.darkened(0.2) if hovered else Palette.GOOD
		look.set_border_width_all(_hud.px(4 if hovered else 2))
	else:
		look.bg_color = Palette.PAPER_DEEP
		look.border_color = Palette.BAD
		look.set_border_width_all(_hud.px(3))
	for state in ["normal", "disabled", "hover"]:
		button.add_theme_stylebox_override(state, look)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and visible:
		_dirty = true


# --- Building blocks ---------------------------------------------------------------

## A cell for an item. `sel` makes it selectable (and draggable after a short hold);
## `target` makes it a place to drop things: a carried slot {row, index} or {storage, cell}.
## `kind`: "normal", "pocket" (smaller) or "wide" (a big thing, or both hands).
## How many: a small number in the cell's bottom-right corner, over the cell, so a count
## never makes the cell taller.
func _count_label(button: Button, n: int) -> void:
	var label := Label.new()
	label.text = str(n)
	label.add_theme_font_size_override("font_size", _hud.px(12))
	label.add_theme_color_override("font_color", Palette.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_right = -_hud.px(4)
	label.offset_bottom = -_hud.px(1)
	button.add_child(label)


func _slot_button(s: Variant, sel: Dictionary, show_count := true, target := {}, kind := "normal") -> Button:
	var button := Button.new()
	if not target.is_empty() or (not sel.is_empty() and s is Dictionary):
		_make_draggable(button, sel if s is Dictionary else {}, target)
	button.custom_minimum_size = _cell_size(kind)
	button.add_theme_font_size_override("font_size", _hud.px(12))
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	if s is Dictionary:
		button.icon = _hud.icon(Data.item(s.id).icon, 24.0 if kind == "pocket" else 28.0, 0.0)
		if show_count and int(s.count) > 1:
			_count_label(button, int(s.count))
		match Data.wetness(s):
			1:
				button.modulate = Color(0.85, 0.92, 1.0)
			2:
				button.modulate = Color(0.65, 0.78, 1.0)
		if not sel.is_empty() and not _selected.is_empty() and is_same(_selected.stack, s):
			button.modulate = Palette.SELECTED
			if _anchor == null:
				_anchor = button
	else:
		button.disabled = sel.is_empty() or sel.get("stack") == null
	if not sel.is_empty() and s is Dictionary:
		button.pressed.connect(func() -> void:
			# Tapping the selected item again closes its actions.
			var same: bool = not _selected.is_empty() and is_same(_selected.stack, s) and _selected.where == sel.where
			_selected = {} if same else sel
			_rebuild())
	return button


func _button(text: String, icon_name: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(_hud.px(48), _hud.px(44))
	button.add_theme_font_size_override("font_size", _hud.px(13))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if not icon_name.is_empty():
		button.icon = _hud.icon(icon_name, 20.0, 4.0)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return button


func _label(text: String, size_dp := 14) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _hud.px(size_dp))
	return label


func _title(text: String) -> Label:
	var label := _label(text, 15)
	label.add_theme_color_override("font_color", Palette.TITLE)
	return label


func _give(id: String, count := 1) -> void:
	var left := _character.inventory.add(Data.stack(id, count))
	_world.drop(_character.cell, left)
