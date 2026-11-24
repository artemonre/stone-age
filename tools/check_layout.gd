## Layout check: lays out every HUD screen at one screen size and lists whatever leaves the
## screen (content of a scrolling list may be taller than its box). Run tools/check_layout.sh
## for a range of phone and tablet sizes. The size comes from --resolution, the dp scale
## from the STONEAGE_DP environment variable.
extends SceneTree
var main
var frame := 0
var bad_total := 0
func _initialize() -> void:
	root.get_node("SaveGame").delete()
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
func _check(label: String) -> void:
	var vp: Rect2 = root.get_visible_rect()
	for c in main.get_node("HUD").find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		# Content of a scrolling list may be taller than its box: only its sides count.
		var scrolled := c.get_parent() is ScrollContainer
		var out_y: bool = (r.end.y > vp.size.y + 1 or r.position.y < -1) and not scrolled
		if r.position.x < -1 or r.end.x > vp.size.x + 1 or out_y:
			# Report only the outermost offender of each branch.
			var parent = c.get_parent()
			if parent is Control and parent.is_visible_in_tree():
				var pr: Rect2 = parent.get_global_rect()
				if pr.position.x < -1 or pr.end.x > vp.size.x + 1 or pr.end.y > vp.size.y + 1:
					continue
			bad_total += 1
			print("  ", label, ": ", c.get_class(), " ", ("'" + str(c.text).left(20) + "'") if (c is Label or c is Button) else str(c.name), " ", r)
func _process(_d: float) -> bool:
	frame += 1
	var hud = main.get_node("HUD")
	var p = main.get_node("World").player
	var data = root.get_node("Data")
	var win = hud._window
	match frame:
		2:
			p.inventory.slots.hands = [data.stack("branches", 4), "both_hands"]
			p.inventory.wear(data.stack("basket"))
			for id in data.discoveries:
				p.knowledge.advance(id, 3)
			for i in 9:
				main.get_node("World").drop(p.cell, data.stack(["stone_axe", "spear", "leaves", "coconut", "aluminium_sheet", "logs", "raw_fish", "tinder", "cloth_strips"][i], 2))
			root.get_node("GameClock").model = 1
			_check("map")
			hud.open_window("body", p.cell)
		4: _check("body"); hud.open_window("inventory", p.cell)
		6:
			_check("inventory")
			var s = p.inventory.slots.hands[0]
			win._selected = {where = "carried", row = "hands", index = 0, stack = s, cell = p.cell}
			win._rebuild()
		9:
			_check("item pop-up")
			win._split_for = win._selected.stack
			win._update_popup()
		11:
			_check("split")
			win._split_for = null
			win._count_for = {id = "drop", label = "Drop: Branches", most = 4, stack = win._selected.stack, amount = true}
			win._update_popup()
		13: _check("amount"); hud.open_window("storage", p.cell)
		14: _check("storage window"); hud.open_window("make", p.cell)
		15: _check("make"); hud.open_window("codex", p.cell)
		17:
			_check("codex")
			win._toggle_codex("pronged_spear")
		19:
			_check("codex entry")
			p.quests.start("tutorial")
			hud.open_window("quests", p.cell)
		20:
			_check("quests")
			win.close()
			var opts = []
			for id in ["gather_leaves", "climb_palm", "chop_palm", "catch_crabs", "pick_up", "look_pile", "observe"]:
				opts.append({id = id, label = data.action(id).label, tool = data.action(id).get("icon", "hand"), enabled = id != "chop_palm", reason = "needs an axe", repeat = 5 if id == "gather_leaves" else 1, repeat_start = 2, repeat_yield = {amount = 4, name = "palm leaves"}})
			hud.show_actions("Coconut palm", opts, p.cell, Vector2(200, 500), Vector2(200, 520))
		21:
			_check("action menu")
			hud._show_group({label = "Gather", options = hud._menu_args[1]})
		22: _check("category"); hud._show_count("gather_leaves", "Gather leaves", 20, 2, {amount = 4, name = "palm leaves"})
		23: _check("counter"); hud.hide_actions(); hud._toggle_settings()
		25:
			_check("settings")
			hud.close_settings()
			hud.open_window("build", p.cell)
		27:
			_check("build window")
			win._build_open = "build_lean_to"
			win._rebuild()
		29:
			_check("build card")
			win.close()
			main._start_building("build_lean_to")
		32:
			_check("placing")
			# The two panels must not cover each other.
			if hud._build_top.get_global_rect().end.y > hud._build_bottom.get_global_rect().position.y:
				bad_total += 1
				print("  placing: the panels overlap")
			main._stop_building()
			hud.show_hint("Chop", main.get_node("World").rules.requirements(p, "build_lean_to", p.cell))
		34:
			_check("hint")
			hud.hide_hint()
			hud.ask_to_go_on("The fire is low", "The fire won't last until you're done: it has about 20 min left, the work 180 min. Go on smoking fish?", func() -> void: pass, func() -> void: pass)
		35:
			_check("question")
			hud.end_question()
			for i in 4: hud.show_message("A long message number %d that goes on to see whether the log wraps on a narrow phone." % i)
		36:
			_check("messages")
			hud._end.show_end("Rescued, against all odds", 123, [["Discoveries made", "26 of 26"], ["Fish caught", "1234"], ["Island explored", "100%"]], func() -> void: pass)
		38:
			_check("end screen")
			print("TOTAL ", bad_total)
			quit()
	return false
