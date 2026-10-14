class_name CountPicker
extends VBoxContainer
## How many times to do something: a title, then − count + and All, then Do it and Cancel.
## Starts at the most that makes sense (docs/design/actions.md).

signal chosen(count: int)
signal cancelled

var _count := 1
var _most := 1
var _label: Label
## What each time brings in ({amount, name, up_to}), shown as "≈ 6 branches".
var _gain := {}
var _gain_label: Label
var _minus: Button
var _plus: Button


func setup(hud: Hud, title: String, most: int, start := -1, gain := {}, confirm := "Do it") -> void:
	_most = maxi(1, most)
	_count = _most if start < 1 else mini(start, _most)
	_gain = gain
	add_theme_constant_override("separation", hud.px(8))
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", hud.px(15))
	heading.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	add_child(heading)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", hud.px(8))
	add_child(row)
	_minus = _button(hud, "−")
	_minus.pressed.connect(func() -> void: _set_count(_count - 1))
	row.add_child(_minus)
	_label = Label.new()
	_label.custom_minimum_size.x = hud.px(36)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", hud.px(18))
	row.add_child(_label)
	_plus = _button(hud, "+")
	_plus.pressed.connect(func() -> void: _set_count(_count + 1))
	row.add_child(_plus)
	var all := _button(hud, "All %d" % _most)
	all.pressed.connect(func() -> void: _set_count(_most))
	row.add_child(all)
	if not _gain.is_empty():
		_gain_label = Label.new()
		_gain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gain_label.add_theme_font_size_override("font_size", hud.px(13))
		add_child(_gain_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", hud.px(8))
	add_child(buttons)
	var go := _button(hud, confirm)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(func() -> void: chosen.emit(_count))
	buttons.add_child(go)
	var cancel := _button(hud, "Cancel")
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(cancelled.emit)
	buttons.add_child(cancel)
	_set_count(_count)


func _set_count(value: int) -> void:
	_count = clampi(value, 1, _most)
	_label.text = str(_count)
	_minus.disabled = _count <= 1
	_plus.disabled = _count >= _most
	if _gain_label:
		_gain_label.text = "%s %d %s" % ["up to" if _gain.get("up_to", false) else "≈", _count * int(_gain.amount), _gain.name]


func _button(hud: Hud, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(hud.px(48), hud.px(44))
	button.add_theme_font_size_override("font_size", hud.px(14))
	return button
