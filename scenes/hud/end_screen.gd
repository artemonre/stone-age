class_name EndScreen
extends Control
## The end of a game (docs/design/endings.md#the-end-screens): on black, the ending's title, the
## days on the island (tally marks and the number), a few plain numbers, and New game.

var _hud: Hud
var _column: VBoxContainer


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
		margin.add_theme_constant_override("margin_" + side, hud.px(20))
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, hud.px(48))
	add_child(margin)
	_column = VBoxContainer.new()
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.add_theme_constant_override("separation", hud.px(12))
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_column)
	hide()


## title: the ending's ("Rescued", "The island won"...); numbers: [[label, value]];
## new_game: what the button does.
func show_end(title: String, days: int, numbers: Array, new_game: Callable) -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	_column.add_child(_line(title, 24, Color("e8e2d0")))
	_column.add_child(_line("1 day on the island" if days == 1 else "%d days on the island" % days, 18, Color("e8e2d0")))
	var gap := Control.new()
	gap.custom_minimum_size.y = _hud.px(12)
	_column.add_child(gap)
	for pair: Array in numbers:
		_column.add_child(_line("%s: %s" % pair, 15, Color("b8b2a4")))
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = _hud.px(24)
	_column.add_child(gap2)
	var button := Button.new()
	# A paper button, plain to see on black.
	button.theme = _hud.paper_theme
	button.text = "New game"
	button.custom_minimum_size = Vector2(_hud.px(160), _hud.px(48))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", _hud.px(16))
	button.pressed.connect(new_game)
	_column.add_child(button)
	show()
	GameClock.hold("end")


func _line(text: String, size_dp: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", _hud.px(size_dp))
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	return label
