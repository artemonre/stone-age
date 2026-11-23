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
	["cliff", "7d766c", "5e5850", "615a52", "4a4540"],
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

## The castaway: a modern person in a shirt, life vest, jeans and sneakers.
const CASTAWAY := [
	"..hhhh...",
	".hhhhhh..",
	".hssss...",
	".hsdsd...",
	"..ssss...",
	".vbbbbv..",
	"svbbbbvs.",
	"s.bbbb.s.",
	"..jjjj...",
	"..j..j...",
	"..j..j...",
	".WW..WW..",
]
const CASTAWAY_COLORS := {h = "4a2c18", s = "e0a878", d = "2a1a10", b = "8fc0e8", v = "e8892c", j = "2f4f8a", W = "f2f2f2"}

const SHADOW := Color(0, 0, 0, 0.22)

## Animals seen on the map (docs/design/living_island.md), drawn like the icons, 10x10.
const ANIMALS := {
	coconut_crab = ["..........", "..........", "..........", "..........", ".P......P.", "PP.PPPP.PP", ".PPPkPkPP.", "..PPPPPP..", ".P.P..P.P.", ".........."],
	seabird = ["..........", "..........", "..........", "EE......EE", ".EEW..WEE.", "...WWWW...", "....WW....", "..........", "..........", ".........."],
	lizard = ["..........", "..........", "..........", "..........", "..........", "..v..v....", ".vvvvvvvk.", "v..v..v...", "..........", ".........."],
	bat = ["..........", "..........", "..........", "k...kk...k", "kk.kkkk.kk", ".kkkkkkkk.", "..k.kk.k..", "..........", "..........", ".........."],
	sea_snake = ["..........", "..........", "..........", "..........", "......kWk.", ".kWkWk...W", "k......kWk", "..........", "..........", ".........."],
	fin = ["..........", "..........", "..........", "....E.....", "...EE.....", "..EEE.....", ".EEEE.....", "lllllllll.", "..........", ".........."],
}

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
## More 10x10 icons: items, needs, conditions and character actions.
const MORE_ICONS := {
	coconut_crab = ["..........", ".P......P.", "PP......PP", ".P.PPPP.P.", "..PPPPPP..", ".PPkPPkPP.", "..PPPPPP..", ".P.P..P.P.", "..........", ".........."],
	egg = ["..........", "..........", "....cc....", "...cWWc...", "..cWcWWc..", "..cWWWcc..", "..cWcWWc..", "...cccc...", "..........", ".........."],
	ginger = ["..........", "..........", "...dd.....", "..dTTd.dd.", ".dTTTTdTTd", ".dTTTTTTd.", "..dTTdTd..", "...dd.d...", "..........", ".........."],
	pandanus_fruit = ["....G.G...", ".....G....", "...aaaa...", "..auauau..", "..aauaua..", "..auaaua..", "..aauaua..", "...aaaa...", "..........", ".........."],
	torch = ["...r......", "..rar.....", "..ruar....", "...aa.....", "....w.....", "....w.....", ".....w....", ".....w....", "......w...", ".........."],
	log = ["..........", "..........", ".wwwwwwTT.", "wwwwwwwTtT", "wwwwwwwTTT", ".wwwwwwTT.", "..........", "..........", "..........", ".........."],
	leaves = ["..........", ".....G....", "....GvG...", "...GvGvG..", "..GvGvGvG.", "...GvGvG..", "....GvG...", ".....w....", ".....w....", ".........."],
	shelter = ["..........", "......w...", ".....wGG..", "....wGGGG.", "...wGGGGG.", "..wGGGGGG.", ".wGGGGGGG.", "w.........", "..........", ".........."],
	firewood = ["..........", "....TwT...", "...TwwwT..", ".TwT.Tww..", "TwwwTTwT..", ".Tww.Tw...", "..TwwTwT..", "...TwwwT..", "....Tw....", ".........."],
	tinder = ["..........", "..........", "...h.h....", "..hhuhh...", ".hhuhhuh..", ".huhhhhh..", "..hhhhh...", "...hhh....", "..........", ".........."],
	stones = ["..........", "..........", "...ee.....", "..eEee....", "..eeEe.ee.", "...ee.eEee", "......eeee", "..........", "..........", ".........."],
	can = ["..........", "...MMMM...", "..mmmmmm..", "..mMMMMm..", "..mmmmmm..", "..mmmmmm..", "..mmmmmm..", "..mmmmmm..", "...mmmm...", ".........."],
	can_full = ["..........", "...mmmm...", "..rrrrrr..", "..rWWrrr..", "..rrWWrr..", "..rrrrrr..", "..rrrrrr..", "..rrrrrr..", "...mmmm...", ".........."],
	snack = ["..........", "..........", ".a.......a", "aauuuuuuaa", ".uuruuruu.", "aauuuuuuaa", ".a.......a", "..........", "..........", ".........."],
	fish = ["..........", "..........", "......ll..", "..lllllll.", "llllllkll.", "..lllllll.", "......ll..", "..........", "..........", ".........."],
	fish_cooked = ["..........", "..........", "......ww..", "..wwwwwww.", "wwwwwwkww.", "..wwwwwww.", "......ww..", "..........", "..........", ".........."],
	clothes = ["..........", "..cc..cc..", ".cccccccc.", ".cccccccc.", "..cccccc..", "..cccccc..", "..cccccc..", "..cccccc..", "..........", ".........."],
	blanket = ["..........", "..........", ".PPPPPPPP.", ".PcPcPcPP.", ".PPPPPPPP.", ".PcPcPcPP.", ".PPPPPPPP.", "..........", "..........", ".........."],
	vest = ["..........", ".aa....aa.", ".aaa..aaa.", ".aaaWWaaa.", ".aaaaaaaa.", ".aaaWWaaa.", ".aaaaaaaa.", ".aaaaaaaa.", "..........", ".........."],
	shirt = ["..........", "..ll..ll..", ".llllllll.", ".llllllll.", "..llllll..", "..llllll..", "..llllll..", "..llllll..", "..........", ".........."],
	jeans = ["..........", "..nnnnnn..", "..nnnnnn..", "..nnn.nn..", "..nn..nn..", "..nn..nn..", "..nn..nn..", "..nn..nn..", "..........", ".........."],
	sneakers = ["..........", "..........", "..........", "..W.......", "..WWW.....", "..WWWWW...", ".kkkkkkkk.", "..........", "..........", ".........."],
	watch = ["...kk.....", "...kk.....", "..mmmm....", ".mWWWWm...", ".mWkWWm...", ".mWWkWm...", "..mmmm....", "...kk.....", "...kk.....", ".........."],
	glasses = ["..........", "..........", "..........", "kk......kk", ".kkk..kkk.", "kgggkkgggk", "kgggk.gggk", ".kkk..kkk.", "..........", ".........."],
	phone = ["..........", "...kkkk...", "...kllk...", "...kllk...", "...kllk...", "...kllk...", "...kkkk...", "...kWkk...", "..........", ".........."],
	sheet = ["..........", "..........", ".mmmmmmm..", ".mMmmmmmm.", "..mmmmMmm.", "..mmmmmmm.", "...mmmmm..", "..........", "..........", ".........."],
	cable = ["..........", "..k.......", "..k..kkk..", "..kkk...k.", ".......k..", "..kkkkk...", ".k........", ".k........", "..........", ".........."],
	belt = ["..........", "..........", "..........", "EEEEEEEEEE", "EeEEmmEEeE", "EEEEmmEEEE", "..........", "..........", "..........", ".........."],
	kit = ["..........", "...WWWW...", "..WWWWWW..", ".WWWrrWWW.", ".WWrrrrWW.", ".WWWrrWWW.", ".WWWWWWWW.", "..........", "..........", ".........."],
	suitcase = ["...kkk....", "...k.k....", ".nnnnnnn..", ".nnnnnnn..", ".nkkkkkn..", ".nnnnnnn..", ".nnnnnnn..", ".k.....k..", "..........", ".........."],
	fire = ["....r.....", "...rar....", "...rar....", "..raura...", "..rauuar..", "..rauuar..", "...raar...", "..wwwwww..", "..........", ".........."],
	fireplace = ["..........", "..........", "...eee....", "..e...e...", ".e.....e..", ".e.....e..", "..e...e...", "...eee....", "..........", ".........."],
	boil = [".l..l.....", "..l..l....", ".l..l.....", "..mmmm....", "..mmmm....", "..mmmm....", "..mmmm....", ".rauar....", "..........", ".........."],
	rest = ["..........", "....kkkk..", ".......k..", "......k...", ".....kkkk.", "kkk.......", "..k.......", ".k........", "kkk.......", ".........."],
	sleep = ["..........", "....uuu...", "...uu.....", "..uu......", "..uu......", "..uu......", "...uu.....", "....uuu...", "..........", ".........."],
	look = ["..........", "..........", "...kkkk...", "..k....k..", ".k..kk..k.", ".k..kk..k.", "..k....k..", "...kkkk...", "..........", ".........."],
	bag = ["..........", "...w..w...", "...w..w...", "..wwwwww..", ".wTTTTTTw.", ".wTTTTTTw.", ".wTTTTTTw.", ".wwwwwwww.", "..........", ".........."],
	heart = ["..........", ".rr...rr..", "rrrr.rrrr.", "rrrrrrrrr.", "rrrrrrrrr.", ".rrrrrrr..", "..rrrrr...", "...rrr....", "....r.....", ".........."],
	temperature = ["....kk....", "...kWWk...", "...kWWk...", "...kWWk...", "...krrk...", "...krrk...", "..krrrrk..", "..krrrrk..", "...kkkk...", ".........."],
	food = ["..........", "......ww..", ".....wwww.", "....wwwww.", "...wwwww..", "..Wwww....", ".WW.......", "W.........", "..........", ".........."],
	wound = ["..........", "....r.....", "...rr.....", "...rrr....", "..rrrrr...", "..rrRrr...", "..rrRRr...", "...rrr....", "..........", ".........."],
	deep_wound = ["....r.....", "...rrr....", "..rrrrr...", "..rrrrr...", ".rrRrrrr..", ".rrRRrrr..", ".rrrRRrr..", "..rrrrr...", "...rrr....", ".........."],
	infection = ["..........", "..v...v...", "...vvv....", "..vvvvv.v.", "vvvkvvkvv.", "..vvvvv...", "...vvv....", "..v...v...", "..........", ".........."],
	fracture = ["..........", ".WW.......", ".WWW......", "..WWW.....", "...WkW....", "....WWW...", ".....WWW..", "......WW..", "..........", ".........."],
	stomach = ["..........", "..........", "...ppp....", "..pppppp..", ".ppp..pp..", ".pp...pp..", ".ppp.ppp..", "..ppppp...", "..........", ".........."],
	coconut = ["..........", "..........", "...TTTT...", "..TttttT..", ".TttttttT.", ".TtttttTT.", ".TttttTTT.", "..TTTTTT..", "...TTTT...", ".........."],
	coconut_meat = ["..........", "..........", "..........", ".tt....tt.", ".tWWWWWWt.", "..tWWWWt..", "...tttt...", "..........", "..........", ".........."],
	shell = ["..........", "..........", "..........", "..........", ".tTTTTTTt.", ".tttttttt.", "..tttttt..", "...tttt...", "..........", ".........."],
	husk = ["..........", "..y.y.y...", ".y.y.y.y..", "..yTyTy...", ".yTyTyTy..", "..yTyTy...", ".y.y.y.y..", "..y.y.y...", "..........", ".........."],
	crab = ["..........", ".r......r.", "rr......rr", ".r.rrrr.r.", "..rrrrrr..", ".rrkrrkrr.", "..rrrrrr..", ".r.r..r.r.", "..........", ".........."],
	crab_cooked = ["..........", ".a......a.", "aa......aa", ".a.aaaa.a.", "..aaaaaa..", ".aakaakaa.", "..aaaaaa..", ".a.a..a.a.", "..........", ".........."],
	shellfish = ["..........", "..........", "...PPP....", "..PcPcP...", ".PPPPPPP..", "..PcPcP.P.", "......PPP.", ".....PcPcP", "......PPP.", ".........."],
	shellfish_cooked = ["..........", "..........", "...TTT....", "..TwTwT...", ".TTTTTTT..", "..TwTwT.T.", "......TTT.", ".....TwTwT", "......TTT.", ".........."],
	spear = [".........W", "........We", ".......w..", "......w...", ".....w....", "....w.....", "...w......", "..w.......", ".w........", "w........."],
	climb = ["...GGG....", "..GGGGG...", "....w.....", "....w.ss..", "...kwk....", "....w.....", "...kwk....", "....w.....", "...www....", ".........."],
	strips = ["..........", "..........", "cccc......", "..cccc....", "....cccc..", "cccc..cccc", "..cccc....", "....cccc..", "......cccc", ".........."],
	bundle = ["....cc....", "...c..c...", "....cc....", "..cccccc..", ".cccccccc.", ".ccTcccTc.", ".cccccccc.", "..cccccc..", "..........", ".........."],
	wraps = ["..........", "..........", "..........", "..c.......", "..ccc.....", "..cTcTc...", ".cccccccc.", "..........", "..........", ".........."],
	sandals = ["..........", "..........", "..........", "..G...G...", "...G.G....", "..GGGGGG..", ".wwwwwwww.", "..........", "..........", ".........."],
	sharp_stone = ["..........", "..........", "......E...", ".....eE...", "....eeeE..", "...eeeeE..", "..eeeeeE..", ".EEEEEEE..", "..........", ".........."],
	shard = ["..........", ".......m..", "......mM..", ".....mmM..", "....mmM...", "...mmM....", "..mmM.....", "..MM......", "..........", ".........."],
	rope = ["..........", "...TTTT...", "..T....T..", ".T..TT..T.", ".T.T..T.T.", ".T..TT..T.", "..T....T..", "...TTTT...", "......T...", ".......T.."],
	basket = ["..........", "...w..w...", "..w....w..", ".TTTTTTTT.", ".TwTwTwTT.", ".TTTTTTTT.", "..TwTwTw..", "..TTTTTT..", "..........", ".........."],
	fish_smoked = ["..........", "..........", "......tt..", "..ttttttt.", "ttttttktt.", "..ttttttt.", "......tt..", "..........", "..........", ".........."],
	catcher = ["..........", ".GGGGGGG..", "..GGGGGGG.", "...w...w..", "...w...w..", "..mbbbbm..", "..mbbbbm..", "...mmmm...", "..........", ".........."],
	small_fish = ["..........", "..........", "..lll.....", "llllkl....", "..lll.....", ".....lll..", "...llllkl.", ".....lll..", "..........", ".........."],
	small_fish_cooked = ["..........", "..........", "..www.....", "wwwwkw....", "..www.....", ".....www..", "...wwwwkw.", ".....www..", "..........", ".........."],
	gig = ["......W.W.", ".....W.W.W", ".....wwww.", "......kw..", ".....w....", "....w.....", "...w......", "..w.......", ".w........", "w........."],
	football = ["..........", "..........", "...tttt...", "..tWtttt..", ".ttWkWktt.", ".tttWkWtt.", "..ttttWt..", "...tttt...", "..........", ".........."],
	papyrus = ["..........", "hh........", "hdddddddh.", "hdkkkdkdh.", ".hdddddddh", ".hdkdkkkdh", ".hdddddddh", ".hdkkdkddh", "..hhhhhhhh", ".........."],
	telephone = ["..........", "TT......TT", "tTT....TTt", "ttT....Ttt", "tt.T..T.tt", "t...TT...t", "..........", "..........", "..........", ".........."],
	poison = ["..........", "..WWWWW...", ".WWWWWWW..", ".WkkWkkW..", ".WkkWkkW..", ".WWWkWWW..", "..WWWWW...", "..W.W.W...", "..........", ".........."],
}
const ICON_COLORS := {
	o = "2a1a10", s = "e0a878", w = "8a5a2c", m = "c8c8c8", M = "5e5e5e",
	g = "7fb3c4", b = "3b7dd8", l = "a8d4f5", t = "5b3a1e", T = "d9b67a",
	y = "9c7430", d = "d9c58a", G = "468f37", r = "d23c2c", R = "8a1c1c",
	k = "1e1e1e", W = "f2f2f2", n = "2f4f8a", c = "d8d0bc", P = "7a4fa0",
	e = "9a9a9a", E = "555555", u = "e8c440", a = "e8892c", v = "6cc04a",
	h = "d8c070", p = "e8a0b0",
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
	for icons: Dictionary in [ICONS, MORE_ICONS]:
		for icon: String in icons:
			_save(_icon_image(icons[icon]), "icons/%s.png" % icon)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "animals"))
	for animal: String in ANIMALS:
		_save(_icon_image(ANIMALS[animal]), "animals/%s.png" % animal)
	_save(_castaway(), "castaway.png")
	_save(_fireplace(), "fireplace.png")
	_save(_pile(), "pile.png")
	_save(_logs(), "logs.png")
	_save(_log_single(), "log_single.png")
	_save(_sheet_single(), "sheet_single.png")
	_save(_sheets_pile(), "sheets_pile.png")
	_save(_big_heap(), "big_heap.png")
	_save(_suitcase(), "suitcase.png")
	_save(_figure(), "figure.png")
	_save(_lean_to(false), "lean_to.png")
	_save(_lean_to(true), "lean_to_metal.png")
	_save(_palm(), "palm.png")
	_save(_rain_catcher(), "rain_catcher.png")
	_save(_icon(), "../../icon.png")
	print("Placeholders written to ", OUT)
	quit()
	# Added later: drawn last, so the older art stays the same.
	_save(_cave(), "cave.png")
	_save(_engine(), "engine.png")
	_save(_hatch(), "hatch.png")
	_save(_rum_barrels(), "rum_barrels.png")
	_save(_x_mark(), "x_mark.png")
	_save(_statue(), "statue.png")
	_save(_fire_spot(), "fire_spot.png")
	_save(_fire_small(), "fire_small.png")
	_save(_bonfire(), "bonfire.png")
	_save(_smoke(), "smoke.png")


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


## Tiles added later draw with their own random numbers, so the older art stays the same.
const LATER_TILES := [
	["shallow", "5fa8e6", "9ccff5", "4f96d6", "3a78b8"],
	["scrub", "6f8f3a", "4f6a26", "5f7f32", "4a5a26"],
	["lagoon", "3fb5c4", "7fd8e0", "35a0b0", "2a8090"],
	["reef", "86cfd2", "e08a6c", "6fb8c0", "8a6a4a"],
	["pools", "8a9298", "5fa8e6", "767e84", "5e6468"],
	["reef_covered", "5aa2dc", "7a86b8", "4a90cc", "3a78b8"],
]
## Coral under the water: more patches on the reef tiles (their own random numbers).
const CORAL := {reef = ["e08a6c", "f2b49a", 14], reef_covered = ["7a86b8", "6a78a8", 10]}


func _tiles() -> Image:
	var all := TILES + LATER_TILES
	var img := Image.create(TILE_W * all.size(), TILE_H, false, Image.FORMAT_RGBA8)
	var saved_seed := _seed
	for i in all.size():
		if i == TILES.size():
			saved_seed = _seed
			_seed = 99
		var t: Array = all[i]
		var ox := i * TILE_W
		_hex(img, ox, 6, Color(t[4]))
		_hex(img, ox, 3, Color(t[1]), Color(t[3]))
		for k in 6:
			var water: bool = t[0].ends_with("water")
			_px(img, ox + 8 + int(_rnd() * 16), 3 + 3 + int(_rnd() * 10), Color(t[2]), 2 if water else 1)
	if all.size() > TILES.size():
		_seed = saved_seed
	var keep := _seed
	_seed = 7
	for i in all.size():
		var coral: Array = CORAL.get(all[i][0], [])
		for k in (0 if coral.is_empty() else int(coral[2])):
			_px(img, i * TILE_W + 9 + int(_rnd() * 14), 6 + int(_rnd() * 10), Color(coral[k % 2]), 2, 1)
	_seed = keep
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


## A cave mouth at the foot of a cliff: a dark arch in rock.
func _cave() -> Image:
	var img := Image.create(20, 14, false, Image.FORMAT_RGBA8)
	_px(img, 1, 3, Color("7d766c"), 18, 11)
	_px(img, 2, 2, Color("8f877a"), 16, 2)
	_px(img, 6, 5, Color("2a2420"), 8, 9)
	_px(img, 5, 7, Color("2a2420"), 10, 7)
	_px(img, 7, 4, Color("3a322c"), 6, 1)
	_px(img, 1, 12, Color("5e5850"), 18, 2)
	return img


## An old plane engine overgrown in the bush: a rusty drum with cylinders and vines.
func _engine() -> Image:
	var img := Image.create(16, 12, false, Image.FORMAT_RGBA8)
	_shadow(img, 8, 10, 8)
	_px(img, 3, 3, Color("7a4a2c"), 10, 7)
	_px(img, 4, 2, Color("9a6038"), 8, 1)
	for x in [2, 5, 8, 11]:
		_px(img, x, 4, Color("5e3a22"), 3, 2)
	_px(img, 6, 5, Color("3a2a1c"), 4, 3)
	_px(img, 1, 6, Color("468f37"), 3, 4)
	_px(img, 12, 3, Color("468f37"), 3, 6)
	_px(img, 7, 1, Color("5a9e3a"), 2, 3)
	return img


## A riveted metal hatch set in the ground.
func _hatch() -> Image:
	var img := Image.create(14, 8, false, Image.FORMAT_RGBA8)
	_px(img, 1, 1, Color("5e5e5e"), 12, 6)
	_px(img, 2, 2, Color("7a7a7a"), 10, 4)
	for x in [2, 5, 8, 11]:
		_px(img, x, 2, Color("3a3a3a"))
		_px(img, x, 5, Color("3a3a3a"))
	_px(img, 6, 3, Color("c8c8c8"), 2, 2)
	return img


## Burned barrel staves around an old fire ring.
func _rum_barrels() -> Image:
	var img := Image.create(16, 10, false, Image.FORMAT_RGBA8)
	_px(img, 5, 5, Color("2a2420"), 6, 3)
	for p in [[2, 4], [12, 3], [3, 7], [11, 7], [7, 2]]:
		_px(img, p[0], p[1], Color("3a2a1c"), 3, 2)
		_px(img, p[0], p[1], Color("6b4a2a"), 1, 1)
	_px(img, 7, 5, Color("8a5a2c"), 2, 1)
	return img


## A stone statue of a young man mid-stride, one arm raised, a stone swallow on the shoulder,
## a rolled papyrus in the other hand; cracks across the face.
func _statue() -> Image:
	var img := Image.create(14, 25, false, Image.FORMAT_RGBA8)
	var stone := Color("a8a49a")
	var dark := Color("7e7a72")
	var crack := Color("4e4a44")
	_shadow(img, 7, 23, 6)
	_px(img, 3, 21, dark, 8, 3) # the base
	_px(img, 4, 15, stone, 2, 6) # legs, mid-stride
	_px(img, 8, 15, stone, 2, 6)
	_px(img, 7, 17, stone, 1, 2)
	_px(img, 4, 8, stone, 6, 8) # body
	_px(img, 8, 8, dark, 2, 8)
	_px(img, 10, 3, stone, 2, 6) # the raised arm
	_px(img, 2, 9, stone, 2, 5) # the other arm, down
	_px(img, 1, 13, Color("e8dcb0"), 2, 3) # the papyrus
	_px(img, 5, 2, stone, 4, 5) # head
	_px(img, 4, 1, dark, 6, 2) # spiky hair
	_px(img, 5, 0, dark, 1, 1)
	_px(img, 8, 0, dark, 1, 1)
	_px(img, 6, 3, crack, 1, 1) # cracks
	_px(img, 7, 4, crack, 1, 2)
	_px(img, 6, 6, crack, 2, 1)
	_px(img, 3, 6, dark, 2, 2) # the swallow on the shoulder
	_px(img, 2, 6, crack, 1, 1)
	return img


## The spot of a small fire on bare ground: ash and a few charred sticks.
func _fire_spot() -> Image:
	var img := Image.create(16, 14, false, Image.FORMAT_RGBA8)
	_px(img, 4, 9, Color("4a4038"), 8, 3)
	_px(img, 5, 8, Color("5e5650"), 6, 1)
	_px(img, 3, 10, Color("2a2018"), 5, 1)
	_px(img, 8, 9, Color("2a2018"), 5, 1)
	return img


## A small fire on the ground, no stones: two frames.
func _fire_small() -> Image:
	var img := Image.create(32, 14, false, Image.FORMAT_RGBA8)
	for f in 2:
		var x := f * 16 + 8
		_px(img, x - 4, 10, Color("4a4038"), 8, 2)
		_px(img, x - 3, 9, Color("5b3a1e"), 6, 1)
		for fl in [["e8452c", -2, -4, 4, 4], ["f08a24", -1, -5, 2, 4], ["ffd23f", 0, -4, 1, 2]]:
			_px(img, x + fl[1], 10 + fl[2] - f, Color(fl[0]), fl[3], fl[4])
	return img


## A bonfire: a wide ring of stones, logs and tall flames: two frames, 24x26 each.
func _bonfire() -> Image:
	var img := Image.create(48, 26, false, Image.FORMAT_RGBA8)
	for f in 2:
		var x := f * 24 + 12
		var y := 21
		for st in [[-9, 0], [-6, 3], [-2, 4], [2, 4], [6, 3], [9, 0], [6, -3], [-6, -3], [0, -4]]:
			_px(img, x + st[0] - 1, y + st[1] - 1, Color("7d7d7d") if st[1] < 0 else Color("9a9a9a"), 3, 2)
		_px(img, x - 6, y - 1, Color("5b3a1e"), 12, 2)
		_px(img, x - 4, y - 2, Color("8a5a2c"), 8, 1)
		for fl in [["e8452c", -5, -12, 10, 11], ["f08a24", -3, -16, 6, 13], ["ffd23f", -1, -13, 2, 8]]:
			_px(img, x + fl[1] + (f if fl[0] == "f08a24" else 0), y + fl[2] - f, Color(fl[0]), fl[3], fl[4])
	return img


## Thick white smoke rising: two frames, 14x22 each.
func _smoke() -> Image:
	var img := Image.create(28, 22, false, Image.FORMAT_RGBA8)
	for f in 2:
		var x := f * 14 + 7
		for p in [[0, 18, 4], [-1 + f, 14, 5], [1 - f, 9, 6], [f, 4, 5], [-1, 0, 4]]:
			var c := Color("e8e8e4") if p[1] > 8 else Color("cfcfcb")
			_px(img, x + p[0] - p[2] / 2, p[1], c, p[2], 4)
	return img


## A red X scratched into the sand.
func _x_mark() -> Image:
	var img := Image.create(9, 7, false, Image.FORMAT_RGBA8)
	for i in 7:
		_px(img, 1 + i, i, Color("d23c2c"))
		_px(img, 7 - i, i, Color("d23c2c"))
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


## Icons get a light one-pixel outline so dark shapes stay visible on dark buttons.
const ICON_OUTLINE := Color("e8e2d0")


func _icon_image(rows: Array) -> Image:
	var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if ICON_COLORS.has(row[x]):
				img.set_pixel(x, y, Color(ICON_COLORS[row[x]]))
	var outlined := img.duplicate()
	for y in 10:
		for x in 10:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < 10 and n.y < 10 and img.get_pixel(n.x, n.y).a > 0.0:
					outlined.set_pixel(x, y, ICON_OUTLINE)
					break
	return outlined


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


func _castaway() -> Image:
	var img := Image.create(12, 14, false, Image.FORMAT_RGBA8)
	_shadow(img, 6, 12, 5)
	for j in CASTAWAY.size():
		var row: String = CASTAWAY[j]
		for i in row.length():
			if CASTAWAY_COLORS.has(row[i]):
				_px(img, 1 + i, j, Color(CASTAWAY_COLORS[row[i]]))
	return img


## A ring of stones without a fire, 16x14 like one fire frame.
func _fireplace() -> Image:
	var img := Image.create(16, 14, false, Image.FORMAT_RGBA8)
	for s in [[-5, 0], [-3, 2], [0, 3], [3, 2], [5, 0], [3, -2], [-3, -2], [0, -3]]:
		_px(img, 8 + s[0] - 1, 10 + s[1] - 1, Color("7d7d7d") if s[1] < 0 else Color("9a9a9a"), 3, 2)
	_px(img, 6, 9, Color("3a2a1a"), 4, 2)
	return img


## A heap of mixed things, 14x10.
func _pile() -> Image:
	var img := Image.create(14, 10, false, Image.FORMAT_RGBA8)
	_shadow(img, 7, 8, 7)
	_px(img, 2, 4, Color("c9a04a"), 9, 4)
	_px(img, 4, 2, Color("8fc0e8"), 6, 3)
	_px(img, 7, 3, Color("d8d0bc"), 5, 4)
	_px(img, 2, 7, Color("6b4a2a"), 10, 1)
	return img


## Logs lying in a stack, 18x10.
func _logs() -> Image:
	var img := Image.create(18, 10, false, Image.FORMAT_RGBA8)
	_shadow(img, 9, 8, 8)
	for l in [[1, 5], [9, 5], [5, 2]]:
		_px(img, l[0], l[1], Color("8a5a2c"), 8, 3)
		_px(img, l[0] + 6, l[1], Color("d9b67a"), 2, 3)
		_px(img, l[0], l[1] + 2, Color("5b3a1e"), 6, 1)
	return img


## One log lying on the ground, 16x8.
func _log_single() -> Image:
	var img := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	_shadow(img, 8, 6, 7)
	_px(img, 2, 3, Color("8a5a2c"), 11, 3)
	_px(img, 2, 3, Color("a8763c"), 11, 1)
	_px(img, 2, 5, Color("5b3a1e"), 11, 1)
	_px(img, 12, 3, Color("d9b67a"), 2, 3)
	_px(img, 13, 4, Color("8a5a2c"))
	return img


## One aluminium sheet lying flat, 16x8.
func _sheet_single() -> Image:
	var img := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	_shadow(img, 8, 6, 7)
	for y in 4:
		_px(img, 2 + y, 2 + y, Color("c8c8c8") if y > 0 else Color("e8e8e8"), 10, 1)
	_px(img, 5, 6, Color("8a8a8a"), 10, 1)
	return img


## Three aluminium sheets stacked, 16x10.
func _sheets_pile() -> Image:
	var img := Image.create(16, 10, false, Image.FORMAT_RGBA8)
	_shadow(img, 8, 8, 7)
	for layer in 3:
		var top := 6 - layer * 2
		for y in 3:
			_px(img, 2 + y + layer, top + y, Color("d8d8d8") if y == 0 else Color("b8b8b8"), 9, 1)
		_px(img, 4 + layer, top + 3, Color("7a7a7a"), 9, 1)
	return img


## A big heap of mixed big things: logs, sheets, wreckage, 22x14.
func _big_heap() -> Image:
	var img := Image.create(22, 14, false, Image.FORMAT_RGBA8)
	_shadow(img, 11, 12, 10)
	_px(img, 2, 8, Color("8a5a2c"), 12, 3)
	_px(img, 13, 8, Color("d9b67a"), 2, 3)
	_px(img, 7, 5, Color("c8c8c8"), 12, 3)
	_px(img, 7, 5, Color("e8e8e8"), 12, 1)
	_px(img, 4, 3, Color("6b4a2a"), 9, 3)
	_px(img, 12, 2, Color("2f4f8a"), 6, 4)
	_px(img, 3, 11, Color("5b3a1e"), 16, 1)
	return img


func _suitcase() -> Image:
	var img := Image.create(14, 13, false, Image.FORMAT_RGBA8)
	_shadow(img, 7, 11, 6)
	_px(img, 5, 0, Color("1e1e1e"), 4, 1)
	_px(img, 5, 1, Color("1e1e1e"), 1, 2)
	_px(img, 8, 1, Color("1e1e1e"), 1, 2)
	_px(img, 2, 3, Color("2f4f8a"), 10, 8)
	_px(img, 2, 3, Color("4a6aa8"), 10, 1)
	_px(img, 2, 7, Color("1e2e5a"), 10, 1)
	_px(img, 3, 11, Color("1e1e1e"))
	return img


## A lean-to, 30x24: a ridgepole on two posts and a slanted roof of leaves (or an aluminium sheet).
func _lean_to(metal: bool) -> Image:
	var img := Image.create(30, 24, false, Image.FORMAT_RGBA8)
	_shadow(img, 15, 21, 13)
	var pole := Color("6b4423")
	_px(img, 4, 6, pole, 1, 15) # back post
	_px(img, 25, 6, pole, 1, 15) # front post
	_px(img, 3, 6, pole, 24, 1) # ridgepole
	var light := Color("c8c8c8") if metal else Color("6fb84a")
	var mid := Color("a8a8a8") if metal else Color("468f37")
	var dark := Color("7a7a7a") if metal else Color("2f6b2a")
	for row in 14:
		# The roof slopes from the ridgepole down to the ground towards the back-left.
		var y := 7 + row
		var x0 := 3 - row / 3
		var width := 24
		var col := light if row < 4 else (mid if row < 10 else dark)
		if not metal and (row % 3 == 2):
			col = dark
		_px(img, x0, y, col, width - row / 2, 1)
	_px(img, 13, 14, Color("2a1a10"), 8, 7) # the dark opening
	return img


## A coconut palm, 26x36: a thin leaning trunk, fronds on top and a cluster of coconuts.
func _palm() -> Image:
	var img := Image.create(26, 36, false, Image.FORMAT_RGBA8)
	var x := 13
	var y := 34
	_shadow(img, x, y, 6)
	# The trunk leans a little to the right as it rises.
	for j in 22:
		var tx := x - 1 + int(j * j / 160.0)
		_px(img, tx, y - 1 - j, Color("8a6a44"), 2, 1)
		if j % 3 == 0:
			_px(img, tx, y - 1 - j, Color("6b4f30"), 2, 1)
	var top := Vector2i(x + 2, y - 23)
	# Fronds: arcs drooping out from the crown.
	for f in [[-11, 3], [-8, -3], [-3, -6], [3, -6], [8, -3], [11, 3], [-6, 5], [6, 5]]:
		var steps := 12
		for k in steps + 1:
			var t := k / float(steps)
			var fx := top.x + int(f[0] * t)
			var fy := top.y + int(f[1] * t + 5.0 * t * t)
			var col := Color("4c9a3a") if f[1] < 0 else Color("2f6b2a")
			_px(img, fx, fy, col, 2, 1)
			if k % 2 == 0 and k > 2:
				_px(img, fx, fy + 1, Color("2f6b2a"))
	for c in [[-2, 1], [1, 2], [-1, 3]]:
		_px(img, top.x + c[0], top.y + c[1], Color("7a5a2c"), 2, 2)
	return img


## A rain catcher, 18x14: a slanted sheet of leaves on two sticks over a hollow of water.
func _rain_catcher() -> Image:
	var img := Image.create(18, 14, false, Image.FORMAT_RGBA8)
	_shadow(img, 9, 12, 8)
	_px(img, 3, 9, Color("6b4f30"), 12, 3)
	_px(img, 4, 9, Color("3b7dd8"), 10, 2)
	_px(img, 5, 9, Color("8fc0e8"), 3, 1)
	_px(img, 4, 3, Color("6b4423"), 1, 7)
	_px(img, 13, 1, Color("6b4423"), 1, 9)
	for row in 4:
		_px(img, 2 + row, 3 - row / 2 + row, Color("468f37") if row % 2 == 0 else Color("6fb84a"), 13 - row, 1)
	return img


## The body figure for the character window, 20x40.
func _figure() -> Image:
	var img := Image.create(20, 40, false, Image.FORMAT_RGBA8)
	var parts: Array[Rect2i] = [
		Rect2i(7, 1, 6, 6), # head
		Rect2i(9, 7, 2, 1), # neck
		Rect2i(5, 8, 10, 13), # body
		Rect2i(2, 8, 3, 12), # left arm
		Rect2i(15, 8, 3, 12), # right arm
		Rect2i(5, 21, 4, 16), # left leg
		Rect2i(11, 21, 4, 16), # right leg
	]
	for r in parts:
		_px(img, r.position.x - 1, r.position.y - 1, Color("6a6a6a"), r.size.x + 2, r.size.y + 2)
	for r in parts:
		_px(img, r.position.x, r.position.y, Color("d0d0d0"), r.size.x, r.size.y)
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
