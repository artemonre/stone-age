class_name StoryScreen
extends Control
## Text on black, a page at a time (docs/design/story.md, endings.md): the opening lines, the
## endings. A tap goes on; after the last page it calls back. The game waits meanwhile.

signal finished

var _hud: Hud
var _pages: Array = []
var _page := 0
var _text: Label
var _done := Callable()


func setup(hud: Hud) -> void:
	_hud = hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, hud.px(32))
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, hud.px(48))
	add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	_text = Label.new()
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", hud.px(20))
	_text.add_theme_color_override("font_color", Color("e8e2d0"))
	column.add_child(_text)
	var hint := Label.new()
	hint.text = "Tap to go on"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", hud.px(12))
	hint.add_theme_color_override("font_color", Color("8a8478"))
	column.add_child(hint)
	hide()


## Shows the pages one by one; `done` runs after the last.
func show_pages(pages: Array, done := Callable()) -> void:
	_pages = pages
	_page = 0
	_done = done
	_text.text = _pages[0]
	show()
	GameClock.hold("story")


func _gui_input(event: InputEvent) -> void:
	# Touches arrive as mouse clicks too.
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed):
		return
	accept_event()
	_page += 1
	if _page < _pages.size():
		_text.text = _pages[_page]
		return
	hide()
	GameClock.release("story")
	finished.emit()
	if _done.is_valid():
		_done.call()
