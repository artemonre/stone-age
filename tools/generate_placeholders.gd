extends SceneTree
## Generates the placeholder pixel art in res://art/placeholder/.
## Run from the project folder:
##   godot --headless --path . --script res://tools/generate_placeholders.gd
## Real art will replace these files later, keeping the same names and sizes.

const OUT := "res://art/placeholder/"

const TILE_W := 32
const TILE_H := 22 # 3 px padding on top + 16 px hex surface + 3 px side depth

# name: [surface, speckle, edge, side]
const TILES := [
	["grass", "5a9e3a", "4c8a30", "4f9033", "6b4a2a"],
	["grass_dark", "468f37", "2f6b2a", "3d7a2f", "6b4a2a"],
	["sand", "d9c58a", "c4ad6e", "c9b47a", "a08a5a"],
	["water", "3b7dd8", "6aa6f0", "3270c4", "2a5aa0"],
	["dirt", "a8844f", "8c6c3c", "957443", "6b4a2a"],
	["stone", "8f8f8f", "a8a8a8", "7a7a7a", "5e5e5e"],
	["fresh_water", "4aa8c0", "8fd0e0", "3f95ad", "2a6f85"],
]

const MAN := [
	"..hhhh...",
	".hhhhhh..",
	".hssss...",
	".hsdsd...",
	"..ssss...",
	".ffffff.w",
	"sffffffsw",
	"s.ffff..w",
	"..ffff...",
	"..s..s...",
	"..s..s...",
	".dd..dd..",
]
const MAN_COLORS := {h = "3a2414", s = "e0a878", f = "8a5a2c", d = "2a1a10", w = "6b4423"}

const SHADOW := Color(0, 0, 0, 0.22)

## 10x10 icons. Tools are shown on action buttons; the rest show in the thought bubble.
const ICONS := {
	hand = [
		"..o.o.o...",
		".osososo..",
		".osososo..",
		".ossssso.o",
		".osssssoso",
		".osssssso.",
		"..osssso..",
		"..osssso..",
		"...oooo...",
		"..........",
	],
	axe = [
		"..........",
		"......MM..",
		".....MmmM.",
		"....wMmmmM",
		"...w.MmmM.",
		"..w...MM..",
		".w........",
		"w.........",
		"..........",
		"..........",
	],
	bottle = [
		"....oo....",
		"...oggo...",
		"....gg....",
		"...gggg...",
		"..gggggg..",
		"..gbbbbg..",
		"..gblbbg..",
		"..gbbbbg..",
		"...gggg...",
		"..........",
	],
	chop = [
		".....MM...",
		"....MmmM..",
		"...wMmmM..",
		"..w..MM...",
		".w........",
		"..tttttt..",
		".tTTTTTTt.",
		".tTTtTTTt.",
		".tttttttt.",
		"..........",
	],
	branches = [
		"........w.",
		".......wG.",
		"..w...w...",
		"..Gw.w....",
		"....w..G..",
		"...w.w.w..",
		"..w...w...",
		".w........",
		"w.........",
		"..........",
	],
	drink = [
		"....b.....",
		"....b.....",
		"...bbb....",
		"...bbb....",
		"..bbbbb...",
		"..blbbb...",
		"..lbbbb...",
		"...bbb....",
		"..........",
		"..........",
	],
	wait = [
		"..yyyyyy..",
		"...g..g...",
		"...gddg...",
		"....dd....",
		"....gg....",
		"...g..g...",
		"...gddg...",
		"..yyyyyy..",
		"..........",
		"..........",
	],
}
const ICON_COLORS := {
	o = "2a1a10", s = "e0a878", w = "8a5a2c", m = "c8c8c8", M = "5e5e5e",
	g = "7fb3c4", b = "3b7dd8", l = "a8d4f5", t = "5b3a1e", T = "d9b67a",
	y = "9c7430", d = "d9c58a", G = "468f37",
}

var _seed := 7


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_tiles(), "hex_tiles.png")
	_save(_tree(), "tree.png")
	_save(_hut(), "hut.png")
	_save(_fire(), "fire.png")
	_save(_rock(), "rock.png")
	_save(_caveman(), "caveman.png")
	_save(_crate(), "crate.png")
	_save(_marker(), "hex_marker.png")
	_save(_bubble(), "bubble.png")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "icons"))
	for icon: String in ICONS:
		_save(_icon_image(ICONS[icon]), "icons/%s.png" % icon)
	_save(_icon(), "../../icon.png")
	print("Placeholders written to ", OUT)
	quit()


func _rnd() -> float:
	_seed = (_seed * 16807) % 2147483647
	return _seed / 2147483647.0


func _save(img: Image, file: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT + file))


func _px(img: Image, x: int, y: int, col: Color, w := 1, h := 1) -> void:
	for j in h:
		for i in w:
			if x + i >= 0 and y + j >= 0 and x + i < img.get_width() and y + j < img.get_height():
				img.set_pixel(x + i, y + j, col)


func _shadow(img: Image, cx: float, cy: float, rx: float) -> void:
	var ry := rx / 3.0
	for y in img.get_height():
		for x in img.get_width():
			if pow((x + 0.5 - cx) / rx, 2) + pow((y + 0.5 - cy) / ry, 2) < 1.0:
				img.set_pixel(x, y, SHADOW)


## Flat-top hexagon squashed to 2:1, 32x16, top-left at (ox, oy).
func _hex(img: Image, ox: int, oy: int, col: Color, edge = null) -> void:
	for r in 16:
		var hw: int = 8 + mini(r, 15 - r)
		_px(img, ox + 16 - hw, oy + r, col, hw * 2)
		if edge:
			_px(img, ox + 16 - hw, oy + r, edge)
			_px(img, ox + 15 + hw, oy + r, edge)
	if edge:
		_px(img, ox + 8, oy, edge, 16)
		_px(img, ox + 8, oy + 15, edge, 16)


func _tiles() -> Image:
	var img := Image.create(TILE_W * TILES.size(), TILE_H, false, Image.FORMAT_RGBA8)
	for i in TILES.size():
		var t: Array = TILES[i]
		var ox := i * TILE_W
		_hex(img, ox, 6, Color(t[4]))
		_hex(img, ox, 3, Color(t[1]), Color(t[3]))
		for k in 6:
			var water: bool = t[0].ends_with("water")
			_px(img, ox + 8 + int(_rnd() * 16), 3 + 3 + int(_rnd() * 10), Color(t[2]), 2 if water else 1)
	return img


func _tree() -> Image:
	var img := Image.create(24, 32, false, Image.FORMAT_RGBA8)
	var x := 12
	var y := 30
	_shadow(img, x, y, 8)
	_px(img, x - 2, y - 9, Color("5b3a1e"), 4, 9)
	_px(img, x - 1, y - 9, Color("7a5030"), 1, 9)
	for j in range(-10, 11):
		for i in range(-10, 11):
			if i * i + j * j * 1.2 < 100:
				var col := Color("468f37")
				if i + j < -6:
					col = Color("6fb84a")
				elif i + j > 6:
					col = Color("2f6b2a")
				if _rnd() < 0.12:
					col = Color("2f6b2a")
				_px(img, x + i, y - 18 + j, col)
	return img


func _hut() -> Image:
	var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	var x := 14
	var y := 26
	_shadow(img, x, y, 12)
	for j in 18:
		var hw := int(j * 0.75) + 1
		for i in range(-hw, hw + 1):
			var col := Color("c9a04a")
			if i < -hw / 3.0:
				col = Color("e0b860")
			elif i > hw / 3.0:
				col = Color("9c7430")
			if j % 4 == 3:
				col = Color("8a6428")
			_px(img, x + i, y - 20 + j, col)
	_px(img, x - 3, y - 6, Color("2a1a10"), 6, 6)
	_px(img, x - 1, y - 23, Color("6b4423"), 2, 4)
	_px(img, x + 1, y - 24, Color("6b4423"), 2, 2)
	return img


## Two animation frames side by side, 16x14 each.
func _fire() -> Image:
	var img := Image.create(32, 14, false, Image.FORMAT_RGBA8)
	for f in 2:
		var x := f * 16 + 8
		var y := 10
		for s in [[-5, 0], [-3, 2], [0, 3], [3, 2], [5, 0], [3, -2], [-3, -2]]:
			_px(img, x + s[0] - 1, y + s[1] - 1, Color("7d7d7d") if s[1] < 0 else Color("9a9a9a"), 3, 2)
		for fl in [["e8452c", -2, -5, 5, 5], ["f08a24", -1, -7, 3, 6], ["ffd23f", 0, -6, 1, 4]]:
			_px(img, x + fl[1], y + fl[2] - f, Color(fl[0]), fl[3], fl[4])
	return img


func _rock() -> Image:
	var img := Image.create(12, 10, false, Image.FORMAT_RGBA8)
	var x := 6
	var y := 8
	_shadow(img, x, y + 1, 5)
	_px(img, x - 4, y - 4, Color("8c8c8c"), 8, 4)
	_px(img, x - 3, y - 6, Color("a8a8a8"), 5, 2)
	_px(img, x - 4, y - 1, Color("6a6a6a"), 8, 1)
	return img


func _caveman() -> Image:
	var img := Image.create(12, 14, false, Image.FORMAT_RGBA8)
	_shadow(img, 6, 12, 5)
	for j in MAN.size():
		var row: String = MAN[j]
		for i in row.length():
			if MAN_COLORS.has(row[i]):
				_px(img, 1 + i, j, Color(MAN_COLORS[row[i]]))
	return img


func _crate() -> Image:
	var img := Image.create(12, 11, false, Image.FORMAT_RGBA8)
	_shadow(img, 6, 9, 6)
	_px(img, 1, 1, Color("a0703c"), 10, 8)
	_px(img, 1, 1, Color("c08a4c"), 10, 2)
	_px(img, 1, 5, Color("7a5028"), 10, 1)
	_px(img, 1, 1, Color("5e3c1e"), 1, 8)
	_px(img, 10, 1, Color("5e3c1e"), 1, 8)
	_px(img, 1, 8, Color("5e3c1e"), 10, 1)
	return img


## Outline of the tapped hex, same canvas as a tile so it lines up.
func _marker() -> Image:
	var img := Image.create(TILE_W, TILE_H, false, Image.FORMAT_RGBA8)
	_hex(img, 0, 3, Color(0, 0, 0, 0), Color(1, 0.95, 0.66, 0.9))
	return img


func _icon_image(rows: Array) -> Image:
	var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if ICON_COLORS.has(row[x]):
				img.set_pixel(x, y, Color(ICON_COLORS[row[x]]))
	return img


## Thought bubble, 20x20: a 20x17 rounded body (icon, then progress bar) with a two-dot tail.
func _bubble() -> Image:
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	var fill := Color("f4f1e8")
	var line := Color("3a3a3a")
	_px(img, 3, 0, line, 14)
	_px(img, 3, 16, line, 14)
	_px(img, 0, 3, line, 1, 11)
	_px(img, 19, 3, line, 1, 11)
	for c in [[1, 2], [2, 1], [17, 1], [18, 2], [1, 14], [2, 15], [17, 15], [18, 14]]:
		_px(img, c[0], c[1], line)
	_px(img, 3, 1, fill, 14, 15)
	_px(img, 2, 2, fill, 16, 13)
	_px(img, 1, 3, fill, 18, 11)
	_px(img, 8, 17, line, 2, 2)
	_px(img, 7, 19, line)
	return img


func _icon() -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color("2a5aa0"))
	_hex(img, 0, 14, Color("6b4a2a"))
	_hex(img, 0, 11, Color("5a9e3a"), Color("4f9033"))
	var fire := _fire()
	img.blend_rect(fire, Rect2i(0, 0, 16, 14), Vector2i(8, 7))
	img.resize(192, 192, Image.INTERPOLATE_NEAREST)
	return img
