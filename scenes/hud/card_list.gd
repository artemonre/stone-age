class_name CardList
extends MarginContainer
## A plain list of cards with their text over the map (docs/design/story.md): the phone's
## messages. Nothing to tap on the cards; Close (or a tap outside) closes it. The game waits
## meanwhile.

var _hud: Hud
var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _cards: VBoxContainer


func setup(hud: Hud) -> void:
	_hud = hud
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for side in ["left", "right"]:
		add_theme_constant_override("margin_" + side, hud.px(16))
	for side in ["top", "bottom"]:
		add_theme_constant_override("margin_" + side, hud.px(48))
	_panel = PanelContainer.new()
	_panel.theme = hud.paper_theme
	_panel.add_theme_stylebox_override("panel", hud.panel_style())
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# The panel takes the height between the margins; the cards scroll inside it.
	_panel.size_flags_vertical = Control.SIZE_FILL
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", hud.px(8))
	_panel.add_child(column)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", hud.px(16))
	_title.add_theme_color_override("font_color", Palette.TITLE)
	column.add_child(_title)
	_subtitle = Label.new()
	_subtitle.add_theme_font_size_override("font_size", hud.px(12))
	_subtitle.add_theme_color_override("font_color", Palette.INK_SOFT)
	column.add_child(_subtitle)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_cards = VBoxContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("separation", hud.px(6))
	scroll.add_child(_cards)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(hud.px(48), hud.px(44))
	close.add_theme_font_size_override("font_size", hud.px(14))
	close.pressed.connect(close_list)
	column.add_child(close)
	hide()


## Shows the cards: [{from, text}].
func show_cards(title: String, subtitle: String, cards: Array) -> void:
	_title.text = title
	_subtitle.text = subtitle
	_subtitle.visible = not subtitle.is_empty()
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for c: Dictionary in cards:
		var card := PanelContainer.new()
		var look := StyleBoxFlat.new()
		look.bg_color = Palette.PAPER_DEEP
		look.set_corner_radius_all(_hud.px(8))
		look.set_content_margin_all(_hud.px(8))
		card.add_theme_stylebox_override("panel", look)
		var box := VBoxContainer.new()
		card.add_child(box)
		var from := Label.new()
		from.text = c.get("from", "")
		from.add_theme_font_size_override("font_size", _hud.px(12))
		from.add_theme_color_override("font_color", Palette.TITLE)
		box.add_child(from)
		var text := Label.new()
		text.text = c.get("text", "")
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_theme_font_size_override("font_size", _hud.px(14))
		box.add_child(text)
		_cards.add_child(card)
	# As wide as a phone allows, no wider than a comfortable reading width.
	var room := get_viewport_rect().size.x - _hud.px(32)
	_panel.custom_minimum_size.x = minf(room, _hud.px(360))
	show()
	GameClock.hold("cards")


func close_list() -> void:
	if visible:
		hide()
		GameClock.release("cards")


func _gui_input(event: InputEvent) -> void:
	# A tap outside the panel closes it.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed \
			and not _panel.get_global_rect().has_point(event.global_position):
		accept_event()
		close_list()
