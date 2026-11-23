class_name TallyMarks
extends VBoxContainer
## The days on the island as tally marks (docs/design/endings.md): four strokes and a line
## across, in as many rows as they need. A tap shows the number under them, a second hides it.

var _hud: Hud
var _days := 0
var _marks: Control
var _plain: Label


func setup(hud: Hud, days: int) -> void:
	_hud = hud
	_days = days
	mouse_filter = Control.MOUSE_FILTER_STOP
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	_marks.resized.connect(_fit)
	add_child(_marks)
	_plain = Label.new()
	_plain.text = "1 day on the island" if days == 1 else "%d days on the island" % days
	_plain.add_theme_font_size_override("font_size", hud.px(13))
	_plain.add_theme_color_override("font_color", Palette.INK_SOFT)
	_plain.hide()
	add_child(_plain)
	_fit.call_deferred()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		accept_event()
		_plain.visible = not _plain.visible


## The width of one group of five, and of one row of strokes.
func _group_width() -> float:
	return _hud.px(30)


func _row_height() -> float:
	return _hud.px(22)


## As many groups per row as the width allows; as many rows as the days need.
func _per_row() -> int:
	return maxi(1, floori(maxf(_marks.size.x, _group_width()) / _group_width()))


func _fit() -> void:
	var groups := ceili(_days / 5.0)
	var rows := maxi(1, ceili(float(groups) / _per_row()))
	var height := rows * _row_height()
	if not is_equal_approx(_marks.custom_minimum_size.y, height):
		_marks.custom_minimum_size.y = height
	_marks.queue_redraw()


func _draw_marks() -> void:
	var ink := Palette.INK
	var width := float(_hud.px(2))
	var gap := _hud.px(5)
	var tall := _row_height() - _hud.px(6)
	for i in _days:
		var group := i / 5
		var in_group := i % 5
		var origin := Vector2((group % _per_row()) * _group_width(), (group / _per_row()) * _row_height() + _hud.px(3))
		if in_group < 4:
			var x := origin.x + _hud.px(3) + in_group * gap
			_marks.draw_line(Vector2(x, origin.y), Vector2(x, origin.y + tall), ink, width)
		else:
			# The fifth day crosses the four.
			_marks.draw_line(Vector2(origin.x, origin.y + tall * 0.8), Vector2(origin.x + 4 * gap + _hud.px(2), origin.y + tall * 0.2), ink, width)
