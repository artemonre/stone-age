class_name ActionRules
extends RefCounted
## What each action needs and what it does. Time, icons and simple costs and gains are
## data (data/actions.json); rules that need code live here. See docs/design/actions.md.

const FIRE_BASE_CHANCE := 0.25
const FIRE_PRACTICE_BONUS := 0.1
const FIRE_MAX_CHANCE := 0.6
## A fresh fire burns this long before it needs feeding.
const FIRST_FIRE_MINUTES := 60.0
const SUN_FIRE_CHANCE := 0.7
const RAW_FOOD_RISK := 0.5
## The fire's stages (docs/design/endings.md): a campfire takes stones and firewood, a bonfire
## logs; both only from a fire fed to the full.
const CAMPFIRE_STONES := 4
const CAMPFIRE_FIREWOOD := 2
const BONFIRE_LOGS := 3
## Green leaves on a fire: how many, and how fresh (gathered less than this many minutes ago).
const SMOKE_LEAVES := 3
const GREEN_LEAVES_AGE := 1440.0
const FIREWOOD_PER_LOG := 6
## Damp wood burns this much as long as dry wood.
const DAMP_FUEL := 0.7
const LEAN_TO_BRANCHES := 6
const LEAN_TO_LEAVES := 8
const REPAIR_ITEMS := 2
## Condition a repair restores, in percent.
const REPAIR_AMOUNT := 30.0
## Footwear wears out with walking: a step on rock counts double, wet footwear wears faster.
## Barefoot, a step can cut the foot (chance per step, by ground).
const ROCKY_WEAR := 2.0
const WET_WEAR := 1.5
const BAREFOOT_CUT := {stone = 0.01, sand = 0.003, shallow = 0.005}
const BAREFOOT_CUT_ELSEWHERE := 0.001
## The wear and cut chances above were set for 10-minute steps; a step is shorter now.
const STEP_SHARE := Character.WALK_MINUTES / 10.0
## On the reef, a step can find a stonefish or cut the foot on coral; footwear helps a lot
## (docs/design/dangers.md). Reaching into the rocks at night where a sea snake rests: a tiny risk.
const STONEFISH_CHANCE := 0.01
const CORAL_CUT_CHANCE := 0.04
const FOOTWEAR_ON_REEF := 0.25
const SEA_SNAKE_BITE := 0.02
## Reading the phone's messages costs this much battery (percent).
const MESSAGES_BATTERY := 1.0
## What the statue's papyrus says (docs/design/island.md; the drawing comes with the art).
const PAPYRUS_TEXT := "A sheet crammed with sketches, arrows and notes scribbled in the margins. Across the top, in big letters: COCONUT TELEPHONE!

1. Two coconut shell halves. Poke a small hole in the middle of each.
2. A long cord through both holes, knotted inside.
3. Pull it TIGHT. Speak into one shell, listen at the other.

In the margin: \"Sound = vibration! The cord carries it. Slack cord = no call.\"
At the bottom, underlined twice: 100% guaranteed."
## Soaking a stonefish sting in hot water breaks the venom down this much.
const SOAK_EASES := 1.0
const WRAP_STRIPS := 3
const SANDAL_LEAVES := 4
## A dull or loose tool takes this much longer (both: twice as long). A blunt spear misses more.
const DULL_SLOWER := 1.5
const BLUNT_SPEAR := 0.6
## Lashing: one piece of rope, or this many cloth strips.
const LASHING_STRIPS := 2
const ROPE_HUSKS := 2
const STONE_BOIL_STONES := 3
const SMOKE_BRANCHES := 2
const CATCHER_BRANCHES := 2
const CATCHER_LEAVES := 4
## Water a drink from a rain catcher takes.
const CATCHER_DRINK := 25.0
## Small fish caught in one sweep of a cloth (0 sometimes: they get away).
const SCOOP_MIN := 0
const SCOOP_MAX := 3
## A fitting tool in hand makes hand work this much quicker (an axe for branches).
const HAND_TOOL_FASTER := 0.6
## Repeated hand work goes on while rest stays above this.
const REPEAT_REST_FLOOR := 20.0
## Shards broken off the sheet in one go, at most.
const SHARDS_AT_ONCE := 4
## Doing something several times in a row: at most this many.
const REPEAT_CAP := 20
## Spear throws offered per fish there is (most throws miss at first).
const THROWS_PER_FISH := 3
## Coconuts brought down by one climb.
const CLIMB_COCONUTS := 3
## Spear fishing: the chance to catch a fish grows with every miss.
const FISH_BASE_CHANCE := 0.3
const FISH_PRACTICE_BONUS := 0.05
const FISH_MAX_CHANCE := 0.7
## A critical need stops the work and asks (docs/design/interruptions.md): [title, text].
const NEED_STOPS := {
	drink = ["Very thirsty", "You badly need to drink."],
	food = ["Very hungry", "You're weak with hunger."],
	temperature = ["Too cold or too hot", "Your body can't take this much longer."],
	sleep = ["Exhausted", "You can hardly keep your eyes open."],
}
## Actions that help with a need aren't stopped by it.
const NEED_HELPS := {
	drink = ["drink", "drink_sea", "drink_rain", "drink_item"],
	food = ["eat"],
	temperature = [],
	sleep = ["sleep", "rest"],
}
## Sleep lasts at least this long (minutes), and at most this long.
const SLEEP_MIN := 30.0
const SLEEP_MAX := 720.0
## Sleeping by day when sick: at least this long (minutes).
const SICK_SLEEP := 180.0
## Resting several times in a row: at most this many hours.
const REST_ROUNDS := 8
## Lighting a fire where one burned before is easier (dry ash, charcoal), and much easier while
## its embers are still warm (EMBERS_MINUTES after it went out).
const RELIGHT_BONUS := 0.2
const EMBERS_BONUS := 0.3
const EMBERS_MINUTES := 360.0
const RELIGHT_MAX_CHANCE := 0.9
## How much a cup of ginger tea eases an upset stomach (severity: 1 when it starts).
const GINGER_EASES := 0.5

var world: World

var _rng := RandomNumberGenerator.new()
## While true, what is at hand includes storage and piles on every hex around the target
## (building takes materials from all around the site).
var _wide := false


func _init(w: World) -> void:
	world = w
	_rng.randomize()


static func is_dry(s: Dictionary) -> bool:
	return Data.wetness(s) == 0


## A burning fire takes damp wood too, not soaked.
static func is_burnable(s: Dictionary) -> bool:
	return Data.wetness(s) <= 1


## Rope, or something that does the job (the crash cable, a seat belt).
static func is_rope(s: Dictionary) -> bool:
	return Data.item(s.id).get("rope", false)


## A piece of clothing or a blanket: something that can be torn, tied or used as a scoop.
static func is_cloth(s: Dictionary) -> bool:
	return Data.item(s.id).has("tears_to")


static func is_container(s: Dictionary) -> bool:
	return Data.item(s.id).has("capacity")


static func has_water(s: Dictionary) -> bool:
	return is_container(s) and s.data.get("water", "") != ""


static func is_empty_container(s: Dictionary) -> bool:
	return is_container(s) and s.data.get("water", "") == ""


## Only metal containers go on the fire for now (docs/design/water.md).
static func is_boilable(s: Dictionary) -> bool:
	return Data.item(s.id).get("metal", false) and s.data.get("water", "") in BOILS


# --- What can be done -------------------------------------------------------

## Actions a hex offers when tapped (its object, its terrain, a pile on it).
func cell_actions(cell: Vector2i) -> Array[String]:
	var result: Array[String] = []
	# Nothing is known about a hex never seen.
	if not world.is_seen(cell):
		return result
	var obj := world.object_at(cell)
	for id: String in Data.actions:
		var target: String = Data.actions[id].get("target", "")
		var ok := false
		if target.begins_with("object:"):
			ok = obj != null and obj.type in target.substr(7).split(",")
		elif target.begins_with("terrain:"):
			ok = obj == null and world.terrain_at(cell) in target.substr(8).split(",")
		elif target == "storage":
			ok = obj != null and obj.storage != null
		elif target == "pile":
			ok = world.pile_at(cell) != null
		elif target.begins_with("pile:"):
			ok = world.pile_at(cell) != null and world.pile_at(cell).storage.count(target.substr(5)) > 0
		elif target == "fire_lit":
			ok = obj != null and obj.type == "fireplace" and obj.fuel > 0.0
		elif target == "fire_unlit":
			ok = obj != null and obj.type == "fireplace" and obj.fuel <= 0.0
		elif target == "any":
			# Observing needs the hex in sight.
			ok = world.terrain_at(cell) != "" and world.in_sight(cell)
		elif target.begins_with("resource:"):
			ok = world.resource_max(cell, target.substr(9)) > 0
		# The papyrus is taken only once.
		if ok and id == "take_papyrus" and obj.used:
			ok = false
		# A fire grows one stage at a time.
		if ok and id == "upgrade_campfire":
			ok = world.fire_stage(obj) == "fire"
		if ok and id == "upgrade_bonfire":
			ok = world.fire_stage(obj) == "campfire"
		# A sign: made bolder until done; taken apart if it has stones, smoothed away if not.
		if ok and id == "make_bolder":
			ok = not world.is_sign_bold(obj)
		if ok and id == "take_apart_sign":
			ok = world.sign_fill(obj) > 0
		if ok and id == "wipe_drawing":
			ok = world.sign_fill(obj) == 0
		# The raft: the deck first, then its parts one by one; Set sail once the deck holds.
		if ok and id == "raft_deck":
			ok = not world.raft_part(obj, "deck")
		if ok and id in ["raft_sail", "raft_oar", "raft_roof"]:
			ok = world.raft_part(obj, "deck") and not world.raft_part(obj, id.substr(5))
		if ok and id == "set_sail":
			ok = world.raft_part(obj, "deck")
		if ok and _known(world.player, id):
			result.append(id)
	return result


func _known(ch: Character, action_id: String) -> bool:
	return ch == null or ch.knowledge.knows_action(action_id)


## Actions on the character themselves (tapping the character).
func self_actions(ch: Character) -> Array[String]:
	var result: Array[String] = []
	var terrain := world.terrain_at(ch.cell)
	for id: String in Data.actions:
		var def: Dictionary = Data.actions[id]
		if def.get("target") != "self":
			continue
		if def.has("terrain") and terrain not in def.terrain:
			continue
		var offered := true
		match id:
			"clean_wound", "bandage", "splint", "soak_hot_water":
				# Treatment is done from the condition in the Body tab (care_options).
				offered = false
			"gather_stones_here", "gather_tinder":
				# Nothing is gathered on a construction's hex.
				offered = not world.is_construction(ch.cell)
		if offered and _known(ch, id):
			result.append(id)
	return result


## The action a tap on a hex does (docs/design/ui.md), "" if the hex has none. A lit fire is
## smart: it cooks if there is raw food at hand ("cook:raw_fish"), else boils if there is water to
## boil, else it is fed (firewood if there is some, otherwise branches).
func main_action(ch: Character, cell: Vector2i) -> String:
	var offered := cell_actions(cell)
	if "add_branches" in offered or "cook" in offered:
		var foods := raw_foods(ch, cell)
		if "cook" in offered and not foods.is_empty():
			return "cook:" + str(foods.keys()[0])
		for boil: String in ["boil_water", "stone_boil"]:
			if boil in offered and missing(ch, boil, cell).is_empty():
				return boil
		if "add_firewood" in offered and _available(ch, cell, "firewood", is_burnable) > 0:
			return "add_firewood"
		if "add_branches" in offered:
			return "add_branches"
	for id: String in Data.main_actions:
		if id in offered:
			return id
	return ""


## The icon of the first thing an action lacks (the missing tool or item), or the action's own.
static func problem_icon(id: String, needs: Array) -> String:
	for need: Dictionary in needs:
		if not need.ok and need.has("icon"):
			return need.icon
	return Data.action(id).get("icon", "hand")


## Constructions the character knows how to build (the Build window), as action ids.
func buildings(ch: Character) -> Array[String]:
	var result: Array[String] = []
	for id: String in Data.actions:
		if Data.actions[id].has("builds") and _known(ch, id):
			result.append(id)
	return result


# --- Self-care from the Body tab (docs/design/ui.md) ----------------------------

## What helps with a condition, as action ids: treatment for an injury, "eat_best" for hunger,
## "drink_best" for thirst. `c` is a body condition, or {type = "hunger"} / {type = "thirst"}.
func care_options(ch: Character, c: Dictionary) -> Array[String]:
	var result: Array[String] = []
	match c.type:
		"hunger":
			result.append("eat_best")
		"thirst":
			result.append("drink_best")
		"wound", "deep_wound":
			if not c.cleaned:
				result.append("clean_wound")
			if not c.bandaged:
				result.append("bandage")
		"poisoned":
			result.append("soak_hot_water")
		_:
			if c.type in Body.FRACTURES and not c.bandaged:
				result.append("splint")
	return result.filter(func(id: String) -> bool: return id.ends_with("_best") or _known(ch, id))


func care_label(id: String) -> String:
	match id:
		"eat_best":
			return "Eat"
		"drink_best":
			return "Drink"
	return Data.action(id).label


func care_requirements(ch: Character, id: String) -> Array:
	var r := []
	match id:
		"eat_best":
			_resource(r, not best_food(ch).is_empty(), "Food at hand", "nothing to eat at hand")
		"drink_best":
			_resource(r, not best_drink(ch).is_empty(), "Something to drink at hand", "nothing to drink at hand")
		_:
			return requirements(ch, id, ch.cell)
	return r


## The task for a care action, or {} if there is nothing to do it with.
func care_task(ch: Character, id: String) -> Dictionary:
	match id:
		"eat_best":
			var food := best_food(ch)
			if food.is_empty():
				return {}
			if food.risk > 0.0:
				world.message.emit("Nothing safer at hand: the %s it is." % Data.item(food.stack.id).name.to_lower())
			return make_item_task("eat", food.stack, ch.cell)
		"drink_best":
			var drink := best_drink(ch)
			if drink.is_empty():
				return {}
			if drink.risk > 0.0:
				world.message.emit("Nothing safer at hand: unboiled water it is.")
			if drink.has("catcher"):
				return make_task("drink_rain", ch.cell)
			return make_item_task("drink_item", drink.stack, ch.cell)
	return make_task(id, ch.cell)


## What is carried, and kept on the character's own hex (its storage and pile).
func _own_hex_stacks(ch: Character) -> Array:
	var stacks: Array = ch.inventory.entries().map(func(e: Dictionary) -> Dictionary: return e.stack)
	var obj := world.object_at(ch.cell)
	var pile := world.pile_at(ch.cell)
	for storage: Storage in [obj.storage if obj else null, pile.storage if pile else null]:
		if storage:
			stacks.append_array(storage.stacks)
	return stacks


## The best food at hand: {stack, risk} or {}. Safest first (raw food is a risk), then what fills
## the most without overfilling (if everything overfills, the least), then what spoils soonest.
func best_food(ch: Character) -> Dictionary:
	var room := 100.0 - float(ch.body.needs.food)
	var filling: float = Body.HUNGER[ch.body.hunger()].get("filling", 1.0)
	var best := {}
	for s: Dictionary in _own_hex_stacks(ch):
		var def := Data.item(s.id)
		if not def.has("eat") or int(s.count) <= 0:
			continue
		var risk := float(def.get("raw_risk", RAW_FOOD_RISK)) if def.get("raw", false) else 0.0
		var option := {stack = s, risk = risk, fill = float(def.eat.food) * filling, spent = _spent(s)}
		if best.is_empty() or _better(option, best, room):
			best = option
	return best


## The best drink at hand: {stack, risk} or {catcher = true, risk} or {}. Never sea water;
## unboiled spring water only when nothing safer is there. Same order as food.
func best_drink(ch: Character) -> Dictionary:
	var room := 100.0 - float(ch.body.needs.water)
	var best := {}
	var options := []
	for s: Dictionary in _own_hex_stacks(ch):
		var def := Data.item(s.id)
		if int(s.count) <= 0:
			continue
		if def.has("drink"):
			options.append({stack = s, risk = 0.0, fill = float(def.drink.get("water", 0.0)), spent = 0.0})
		elif has_water(s) and s.data.water != "sea":
			var risk: float = world.water_risk if s.data.water == "stream" else 0.0
			options.append({stack = s, risk = risk, fill = float(def.capacity), spent = 0.0})
	var catcher := world.object_at(ch.cell)
	if catcher and catcher.type == "rain_catcher" and catcher.water >= CATCHER_DRINK:
		options.append({catcher = true, risk = 0.0, fill = CATCHER_DRINK, spent = 0.0})
	for option: Dictionary in options:
		if best.is_empty() or _better(option, best, room):
			best = option
	return best


## Is option a better pick than b, with this much room left in the need?
static func _better(a: Dictionary, b: Dictionary, room: float) -> bool:
	if not is_equal_approx(a.risk, b.risk):
		return a.risk < b.risk
	var a_fits: bool = a.fill <= room + 0.5
	var b_fits: bool = b.fill <= room + 0.5
	if a_fits != b_fits:
		return a_fits
	if not is_equal_approx(a.fill, b.fill):
		return a.fill > b.fill if a_fits else a.fill < b.fill
	return a.spent > b.spent


## How much of its keeping time a stack has used up (0 fresh, 1 gone).
static func _spent(s: Dictionary) -> float:
	var days := float(Data.item(s.id).get("decay_days", 0.0))
	if days <= 0.0:
		return 0.0
	return float(s.get("data", {}).get("_age", 0.0)) / (days * GameClock.MINUTES_PER_DAY)


## Why an action can't be done right now (the first thing it lacks); empty if it can.
func missing(ch: Character, id: String, cell: Vector2i) -> String:
	for need: Dictionary in requirements(ch, id, cell):
		if not need.ok:
			return need.why
	return ""


## Everything an action needs here and now, in order: [{kind, label, ok, why}].
## kind is "resource" (things to have at hand: materials, tools, a container) or "condition"
## (the place, the weather, the fire having room...). label says it for the player ("Stones 2/4"),
## why says what is missing ("needs 4 stones"). Building takes materials from the hexes
## around the site too.
func requirements(ch: Character, id: String, cell: Vector2i, food := "") -> Array:
	var def := Data.action(id)
	var builds: String = def.get("builds", "")
	var was_wide := _wide
	_wide = not builds.is_empty()
	var r := []
	if not builds.is_empty():
		_condition(r, world.is_seen(cell), "A place you know", "you haven't been there yet")
		_condition(r, world.object_at(cell) == null, "Nothing else stands here", "something already stands here")
		_condition(r, world.is_passable(cell) and world.terrain_at(cell) != "shallow", "Dry, open land", "not in the water")
		_condition(r, cell == ch.next_cell() or not world.find_path(ch.next_cell(), cell).is_empty(),
			"You can get there", "you can't get there")
	elif id in ["rest", "sleep"]:
		_condition(r, world.terrain_at(cell) != "shallow", "Out of the water", "not in the water")
	var tool: String = def.get("tool", "")
	if not tool.is_empty():
		var name := "an axe" if tool == "axe" else "a " + tool
		_resource(r, not _usable_tool(ch, cell, tool).is_empty(), name.capitalize(), "needs %s" % name)
		r[-1].icon = tool
	# Gathering: something must be left here (it grows back).
	if def.get("special", "") == "gather_food":
		_condition(r, world.resource_left(cell, def.resource) > 0, "Some left here", "none left here for now")
	match id:
		"gather_tinder":
			_condition(r, not Weather.raining, "Dry weather", "everything is wet")
		"fill_container", "fill_sea":
			_resource(r, _has(ch, cell, is_empty_container), "An empty container", "needs an empty container")
			if world.terrain_at(cell) == "fresh_water":
				_condition(r, world.pool_water >= 10.0, "Water in the pool", "the pool is dry")
		"drink":
			if world.terrain_at(cell) == "fresh_water":
				_condition(r, world.pool_water >= World.POOL_DRINK, "Water in the pool", "the pool is nearly dry")
		"upgrade_campfire":
			_items(r, ch, cell, "stones", CAMPFIRE_STONES)
			_items(r, ch, cell, "firewood", CAMPFIRE_FIREWOOD, is_burnable)
			_condition(r, _fire_full(cell), "The fire fed to the full", "feed the fire to the full first")
		"upgrade_bonfire":
			_items(r, ch, cell, "logs", BONFIRE_LOGS)
			_condition(r, _fire_full(cell), "The fire fed to the full", "feed the fire to the full first")
		"add_green_leaves":
			_items(r, ch, cell, "leaves", SMOKE_LEAVES, is_green, "Fresh palm leaves", "needs %d fresh palm leaves" % SMOKE_LEAVES)
		"make_bolder":
			_resource(r, _available(ch, cell, "stones") + _available(ch, cell, "logs") > 0, "Stones or logs", "needs stones or logs")
		"build_raft":
			_condition(r, world.terrain_at(cell) == "sand" and world.neighbors(cell).any(func(n: Vector2i) -> bool: return world.terrain_at(n) in ["shallow", "water", "lagoon"]),
				"A beach right by the sea", "needs a beach right by the sea")
			_condition(r, world.find_raft() == null, "No other raft", "there is a raft already")
		"raft_deck":
			_resource(r, _available(ch, cell, "logs") + _ropes_at_hand(ch, cell) > 0, "Logs or rope", "needs logs or rope")
		"raft_sail":
			_items(r, ch, cell, "logs", 1)
			_items(r, ch, cell, "pandanus_sail", 1)
			_resource(r, _ropes_at_hand(ch, cell) >= 1, "Rope", "needs rope")
		"raft_oar":
			_items(r, ch, cell, "branches", 1)
			_items(r, ch, cell, "firewood", 1)
			_resource(r, _ropes_at_hand(ch, cell) >= 1, "Rope", "needs rope")
		"raft_roof":
			_items(r, ch, cell, "branches", RAFT_ROOF_BRANCHES)
			_roof(r, ch, cell, LEAN_TO_LEAVES)
		"set_sail":
			var raft := world.object_at(cell)
			for part: String in ["sail", "oar", "roof"]:
				var label: String = {sail = "A mast and a sail", oar = "A steering oar", roof = "A roof against the sun"}[part]
				_condition(r, raft != null and world.raft_part(raft, part), label, "needs " + label.to_lower())
		"light_fire":
			_items(r, ch, cell, "tinder", 1, is_dry, "Dry tinder", "needs tinder and 2 branches")
			_items(r, ch, cell, "branches", 2, is_dry, "Dry branches", "needs tinder and 2 branches")
		"add_branches":
			_items(r, ch, cell, "branches", 1, is_burnable, "Branches, not soaked", "needs branches that aren't soaked")
			_condition(r, _fire_room(cell, "branches") >= 1, "Room in the fire", "the fire is full")
		"add_firewood":
			_items(r, ch, cell, "firewood", 1, is_burnable, "Firewood, not soaked", "needs firewood that isn't soaked")
			_condition(r, _fire_room(cell, "firewood") >= 1, "Room in the fire", "the fire is full")
		"boil_water":
			_resource(r, _has(ch, cell, _boilable(ch)), "A can with water", "needs a can with water")
		"stone_boil":
			_items(r, ch, cell, "stones", STONE_BOIL_STONES)
			_resource(r, _has(ch, cell, _untreated), "A container with water", "needs a container with water")
		"smoke_fish":
			var fish := _available(ch, cell, "raw_fish") + _available(ch, cell, "cooked_fish")
			_resource(r, fish >= 1, "Fish", "needs fish")
			_items(r, ch, cell, "branches", SMOKE_BRANCHES, Callable(), "Branches for a rack", "needs %d branches for a rack" % SMOKE_BRANCHES)
		"build_rain_catcher":
			_items(r, ch, cell, "branches", CATCHER_BRANCHES)
			_roof(r, ch, cell, CATCHER_LEAVES)
		"drink_rain":
			var catcher := world.object_at(cell)
			_condition(r, catcher == null or catcher.water >= CATCHER_DRINK, "Enough water in it", "not enough water in it")
		"fill_rain":
			var catcher := world.object_at(cell)
			_resource(r, _has(ch, cell, is_empty_container), "An empty container", "needs an empty container")
			_condition(r, catcher == null or catcher.water >= 10.0, "Enough water in it", "not enough water in it")
		"cook":
			if food.is_empty():
				_resource(r, not _raw_food(ch, cell).is_empty(), "Raw food", "needs raw food")
			else:
				_items(r, ch, cell, food, 1)
		"clean_wound":
			_resource(r, _has(ch, cell, has_water), "Water", "needs water")
		"bandage":
			_resource(r, _has_dressing(ch, cell), "A cloth strip or the first-aid kit", "needs a cloth strip or the first-aid kit")
		"soak_hot_water":
			_condition(r, world.lit_fire_near(ch.cell) != null, "A fire next to you, to heat water", "needs a fire to heat water")
			_resource(r, _has(ch, cell, has_water), "A container of water", "needs a container of water")
		"splint":
			_items(r, ch, cell, "branches", 1, Callable(), "", "needs a branch")
			_resource(r, _has_dressing(ch, cell), "A cloth strip or the first-aid kit", "needs a cloth strip or the first-aid kit")
		"drag_suitcase":
			_condition(r, not ch.inventory.is_dragging(), "Not dragging anything", "already dragging")
		"climb_palm":
			_resource(r, _has(ch, cell, is_rope), "Rope (or a cable, a seat belt)", "needs rope (a cable or a seat belt)")
			var palm := world.object_at(cell)
			_condition(r, palm == null or palm.coconuts > 0, "Coconuts up there", "no coconuts up there")
		"catch_coconut_crab":
			_condition(r, not GameClock.is_daylight(), "At night (they hide by day)", "they hide in their burrows by day")
		"collect_eggs":
			_resource(r, _has(ch, cell, is_rope), "Rope (or a cable, a seat belt)", "needs rope to climb the cliff")
		"gather_shellfish":
			if world.terrain_at(cell) in ["pools", "reef"]:
				_condition(r, world.reef_open(), "Low tide", "the tide is in")
		"brew_ginger_tea":
			_items(r, ch, cell, "ginger", 1)
			_resource(r, _has(ch, cell, _brewable(ch)), "A container of fresh water that can go on the fire",
				"needs a container of fresh water that can go on the fire")
		"scoop_fish":
			_resource(r, _has(ch, cell, is_cloth), "A piece of clothing", "needs a piece of clothing")
			_condition(r, world.resource_left(cell, "small_fish") > 0, "Small fish here", "no small fish here right now")
		"spear_fish":
			_condition(r, world.resource_left(cell, "fish") > 0, "Fish here", "no fish here right now")
		"build_lean_to":
			_condition(r, world.has_shelter_support(cell), "A tree or the foot of a cliff next to it", "needs a tree, or the foot of a cliff")
			_items(r, ch, cell, "logs", 1)
			_items(r, ch, cell, "branches", LEAN_TO_BRANCHES)
			_roof(r, ch, cell, LEAN_TO_LEAVES)
		"build_hut":
			_items(r, ch, cell, "logs", HUT_LOGS)
			_items(r, ch, cell, "branches", HUT_BRANCHES)
			_resource(r, _ropes_at_hand(ch, cell) >= HUT_ROPES, "Rope %d/%d" % [mini(_ropes_at_hand(ch, cell), HUT_ROPES), HUT_ROPES], "needs %d ropes" % HUT_ROPES)
			_hut_leaves(r, ch, cell, HUT_LEAVES, HUT_LEAVES_WITH_SHEET)
		"upgrade_hut":
			_items(r, ch, cell, "logs", HUT_LOGS - 1)
			_items(r, ch, cell, "branches", HUT_BRANCHES - LEAN_TO_BRANCHES)
			_resource(r, _ropes_at_hand(ch, cell) >= HUT_ROPES, "Rope %d/%d" % [mini(_ropes_at_hand(ch, cell), HUT_ROPES), HUT_ROPES], "needs %d ropes" % HUT_ROPES)
			_hut_leaves(r, ch, cell, HUT_UPGRADE_LEAVES, HUT_UPGRADE_LEAVES)
		"repair_shelter":
			var shelter := world.shelter_at(cell)
			_condition(r, shelter == null or shelter.durability < 99.0, "Needs repair", "it's in good shape")
			var enough := _available(ch, cell, "leaves") >= REPAIR_ITEMS or _available(ch, cell, "branches") >= REPAIR_ITEMS
			_resource(r, enough, "%d leaves or %d branches" % [REPAIR_ITEMS, REPAIR_ITEMS], "needs %d leaves or branches" % REPAIR_ITEMS)
		"bedding_grass", "bedding_leaves":
			var bed: Dictionary = World.BEDDING[def.bedding]
			var bed_name: String = Data.item(bed.item).name.to_lower()
			_items(r, ch, cell, bed.item, int(bed.count), is_dry, "Dry " + bed_name, "needs %d dry %s" % [bed.count, bed_name])
	_wide = was_wide
	return r


## How many of an action's requirements of one kind are met: [met, all].
static func count_met(needs: Array, kind: String) -> Array:
	var met := 0
	var all := 0
	for need: Dictionary in needs:
		if need.kind == kind:
			all += 1
			met += 1 if need.ok else 0
	return [met, all]


func _condition(r: Array, ok: bool, label: String, why: String) -> void:
	r.append({kind = "condition", ok = ok, label = label, why = why})


func _resource(r: Array, ok: bool, label: String, why: String) -> void:
	r.append({kind = "resource", ok = ok, label = label, why = why})


## A number of one item at hand: "Stones 2/4".
func _items(r: Array, ch: Character, cell: Vector2i, id: String, count: int, filter := Callable(),
		label := "", why := "") -> void:
	var have := _available(ch, cell, id, filter)
	var item_name: String = Data.item(id).name
	if label.is_empty():
		label = item_name
	if why.is_empty():
		var lower := item_name.to_lower()
		# "needs 4 logs", "needs an aluminium sheet" (names like Stones or Firewood stay as they are).
		var plural := lower if lower.ends_with("s") or lower in ["firewood", "tinder"] else lower + "s"
		why = "needs %d %s" % [count, plural] if count > 1 else ("needs an %s" if lower[0] in "aeiou" else "needs a %s") % lower
	_resource(r, have >= count, "%s %d/%d" % [label, mini(have, count), count], why)
	r[-1].icon = Data.item(id).get("icon", "hand")


## A roof: so many palm leaves, or one metal sheet.
func _roof(r: Array, ch: Character, cell: Vector2i, leaves: int) -> void:
	var have := _available(ch, cell, "leaves")
	var ok := have >= leaves or _available(ch, cell, "aluminium_sheet") >= 1
	_resource(r, ok, "Leaves %d/%d or a metal sheet" % [mini(have, leaves), leaves],
		"needs %d leaves or a metal sheet" % leaves)


func make_task(id: String, cell: Vector2i) -> Dictionary:
	var task: Dictionary = Data.action(id).duplicate(true)
	task.kind = "act"
	task.id = id
	task.target = cell
	task.minutes = float(task.get("minutes", 0))
	return task


## A task done with a carried item (eating, drinking, focusing sunlight).
func make_item_task(id: String, stack: Dictionary, cell: Vector2i) -> Dictionary:
	var task := make_task(id, cell)
	task.stack = stack
	return task


# --- Doing it ---------------------------------------------------------------

# --- Doing things several times ------------------------------------------------

## The most times an action on a hex (or on oneself) makes sense in a row right now:
## as much fuel as the fire takes, as many crabs as there are, as much as the hands hold...
func max_repeat(ch: Character, id: String, cell: Vector2i) -> int:
	var def := Data.action(id)
	var n := 1
	match def.get("special", ""):
		"fuel":
			n = mini(_available(ch, cell, def.fuel, is_burnable), _fire_room(cell, def.fuel))
		"gather_food":
			n = ceili(world.resource_left(cell, def.resource) / float(def.take))
		"spear_fish":
			n = world.resource_left(cell, "fish") * THROWS_PER_FISH
		"scoop":
			n = world.resource_left(cell, "small_fish")
		"climb":
			var palm := world.object_at(cell)
			n = ceili(palm.coconuts / float(CLIMB_COCONUTS)) if palm else 1
		"drink_source":
			n = _sips(ch.body.needs.water, 25.0)
		"drink_catcher":
			var catcher := world.object_at(cell)
			n = mini(_sips(ch.body.needs.water, CATCHER_DRINK), floori(catcher.water / CATCHER_DRINK) if catcher else 1)
		_:
			if def.get("resting", false):
				# Resting is also for healing and for passing time: several hours in a row.
				n = REST_ROUNDS
			elif def.has("gives") and def.get("hands", false):
				# What doesn't fit in the hands is put down: as many rounds as there is energy for.
				var cost := float(def.get("costs", {}).get("rest", 0.0))
				n = floori((ch.body.needs.rest - REPEAT_REST_FLOOR) / cost) if cost > 0.0 else REPEAT_CAP
			elif def.has("gives"):
				n = _fits(ch, def.gives)
	return clampi(n, 1, REPEAT_CAP)


## Where the counter for repeated hand gathering starts: enough rounds for one armful.
func repeat_start(ch: Character, id: String, most: int) -> int:
	var def := Data.action(id)
	if not (def.get("hands", false) and def.has("gives")):
		return most
	var item: String = def.gives.keys()[0]
	var held := ch.inventory.count(item)
	var room := maxi(1, Data.max_stack(item) - held)
	return clampi(ceili(room / float(def.gives[item])), 1, most)


## What one round of an action brings in, for the counter ("≈ 6 branches"): {amount, name}.
func repeat_yield(id: String) -> Dictionary:
	var def := Data.action(id)
	if def.has("gives"):
		var item: String = def.gives.keys()[0]
		return {amount = int(def.gives[item]), name = Data.item(item).name.to_lower()}
	if def.get("special", "") == "gather_food":
		return {amount = int(def.take), name = Data.item(def.item).name.to_lower(), up_to = true}
	return {}


## The most times an item action makes sense: as many as there are, as much as one can eat...
func max_repeat_item(ch: Character, id: String, sel: Dictionary) -> int:
	var s: Dictionary = sel.stack
	var def := Data.item(s.id)
	var have := _available(ch, ch.cell, s.id)
	var n := 1
	match id:
		"wrap_blanket":
			n = REST_ROUNDS
		"eat":
			n = mini(have, _sips(ch.body.needs.food, float(def.eat.food)))
		"drink_item":
			if def.has("drink"):
				n = mini(have, _sips(ch.body.needs.water, float(def.drink.get("water", 20.0))))
			else:
				var full := _available(ch, ch.cell, s.id, has_water)
				n = mini(full, _sips(ch.body.needs.water, float(def.capacity)))
		"open_coconut", "tear_strips":
			n = have
		"knap_stone":
			n = have - 1
		"twist_rope":
			n = have / ROPE_HUSKS
		"make_wraps":
			n = have / WRAP_STRIPS
		"weave_sandals":
			n = have / SANDAL_LEAVES
	return clampi(n, 1, REPEAT_CAP)


## The most times a recipe can be made from what is at hand.
func max_recipe(ch: Character, id: String) -> int:
	var make := Data.recipe(id)
	var n := REPEAT_CAP
	for item: String in make.get("uses", {}):
		n = mini(n, _available(ch, ch.cell, item) / int(make.uses[item]))
	if "hammerstone" in make.get("tools", []):
		n = mini(n, _available(ch, ch.cell, "stones") - 1)
	if "sheet" in make.get("tools", []):
		n = mini(n, SHARDS_AT_ONCE)
	if make.get("lashing", false):
		var ropes := 0
		for item: String in Data.items:
			if Data.item(item).get("rope", false):
				ropes += _available(ch, ch.cell, item)
		n = mini(n, ropes + _available(ch, ch.cell, "cloth_strips") / LASHING_STRIPS)
	return clampi(n, 1, REPEAT_CAP)


## Before the next round of a repeated action: why it can't go on (empty if it can). An item
## used up is replaced by another of the same kind, from the hands, pockets or storage at hand.
func can_continue(ch: Character, task: Dictionary) -> String:
	var id: String = task.id
	var target_kind: String = Data.action(id).get("target", "")
	if task.has("recipe"):
		for need: Dictionary in recipe_needs(ch, task.recipe):
			if not need.ok:
				return "something is missing"
		return ""
	if target_kind == "item":
		if not _restock(ch, task):
			return "none left"
		match id:
			"eat":
				if ch.body.needs.food >= 99.0:
					return "you're full"
			"drink_item":
				if ch.body.needs.water >= 99.0:
					return "you're not thirsty"
		if id in ["eat", "drink_item"]:
			return ""
		var sel := _carried_sel(ch, task.stack)
		for option: Dictionary in item_actions(ch, sel):
			if option.id == id and not option.enabled:
				return option.reason
		return ""
	if target_kind not in ["self", "none", "build"] and id not in cell_actions(task.target):
		return "it's not there any more"
	var reason := missing(ch, id, task.target)
	if not reason.is_empty():
		return reason
	if task.has("gives") and not task.get("hands", false) and _fits(ch, task.gives) < 1:
		return "your hands are full"
	if task.get("hands", false) and task.has("gives") and ch.body.needs.rest < REPEAT_REST_FLOOR:
		return "you're too tired"
	if task.get("special", "") in ["drink_source", "drink_catcher"] and ch.body.needs.water >= 99.0:
		return "you're not thirsty"
	if task.get("resting", false) and ch.body.needs.rest >= 99.0 and ch.body.conditions.is_empty():
		return "you're rested"
	return ""


## Work done with bare hands: a fitting tool goes into (or stays in) a hand and makes it
## quicker; everything else in the hands is put away, or put down on the ground. Work that
## brings nothing into the hands (drinking, lighting a fire) just puts things down for a
## moment and picks them up again: the hands stay as they are.
func _free_hands_for(ch: Character, task: Dictionary) -> void:
	if not (task.has("gives") or task.get("special", "") == "gather_food"):
		return
	var tool := {}
	for kind: String in task.get("hand_tools", []):
		var entry := ch.inventory.find(func(s: Dictionary) -> bool: return _fits_tool(s, kind))
		if not entry.is_empty():
			tool = entry.stack
			break
	if not tool.is_empty():
		var entry := ch.inventory.find(func(s: Dictionary) -> bool: return is_same(s, tool))
		world.drop_all(ch.cell, ch.inventory.bring_to_hand(entry.row, entry.index))
		task.minutes *= HAND_TOOL_FASTER
	var put_down: Array[String] = []
	var hands: Array = ch.inventory.slots.hands
	for i in 2:
		var s = hands[i]
		if not (s is Dictionary) or is_same(s, tool):
			continue
		# More of the same goes onto the armful already held; once it's full, onto the ground.
		if _gathers(task, s):
			continue
		ch.inventory.remove_at("hands", i)
		var left := ch.inventory.stash(s)
		if left.count > 0:
			world.drop(ch.cell, left)
			put_down.append(Data.item(left.id).name.to_lower())
	ch.inventory.changed.emit()
	if not put_down.is_empty() and int(task.get("round", 1)) <= 1:
		world.message.emit("You put down the %s to free your hands." % " and the ".join(put_down))


## Whether a held stack is what this work brings in (stones while gathering stones).
static func _gathers(task: Dictionary, s: Dictionary) -> bool:
	var item: String = task.get("item", "")
	if task.has("gives"):
		item = task.gives.keys()[0]
	return s.id == item and Data.stackable(s, Data.stack(item))


static func _fits_tool(s: Dictionary, kind: String) -> bool:
	var def := Data.item(s.id)
	match kind:
		"blade":
			return def.get("blade", false)
		_:
			return def.get("tool") == kind and float(s.data.get("handle", 100.0)) > 0.0


## What hand work brings in. With a tool in one hand, an armful can't be held: it goes into
## pockets or the bag if it fits, otherwise on the ground, whole. A single thing goes into
## the free hand.
func _give_from_work(ch: Character, task: Dictionary, item: Dictionary) -> void:
	var hands: Array = ch.inventory.slots.hands
	var tool_in_hand := false
	for kind: String in task.get("hand_tools", []):
		for s in hands:
			if s is Dictionary and _fits_tool(s, kind):
				tool_in_hand = true
	var first := int(task.get("round", 1)) <= 1
	if not tool_in_hand or not ch.inventory.needs_both_hands(item):
		var rest := ch.inventory.add(item)
		if rest.count > 0:
			world.drop(ch.cell, rest)
			if first:
				world.message.emit("Hands full: %s left on the ground." % Data.stack_name(rest))
		return
	var left := ch.inventory.stash(item)
	if left.count > 0:
		world.drop(ch.cell, left)
		if first:
			world.message.emit("The %s go on the ground: one hand holds a tool." % Data.item(left.id).name.to_lower())


## How many more of a fuel the fire takes before it is full.
func _fire_room(cell: Vector2i, fuel: String) -> int:
	var fire := world.object_at(cell)
	if fire == null or fire.type != "fireplace":
		return 0
	return floori((world.max_fuel(fire) - fire.fuel) / float(Data.item(fuel).fuel_minutes))


func _fire_full(cell: Vector2i) -> bool:
	var fire := world.object_at(cell)
	return fire != null and fire.type == "fireplace" and world.is_fire_full(fire)


## Palm leaves gathered less than about a day ago: green enough to smoke.
static func is_green(s: Dictionary) -> bool:
	return float(s.get("data", {}).get("_age", 0.0)) < GREEN_LEAVES_AGE


## How many portions of `step` fill a need that is at `value` (at least one).
static func _sips(value: float, step: float) -> int:
	return maxi(1, ceili((100.0 - value) / maxf(1.0, step)))


## How many times these gains fit in the hands, pockets and bag.
func _fits(ch: Character, gives: Dictionary) -> int:
	var trial := Inventory.new()
	trial.slots = ch.inventory.slots.duplicate(true)
	trial.worn = ch.inventory.worn.duplicate(true)
	trial.blocked_hands = ch.inventory.blocked_hands
	for n in REPEAT_CAP:
		for item: String in gives:
			if trial.add(Data.stack(item, int(gives[item]))).count > 0:
				return n
	return REPEAT_CAP


## The item task's stack, or another of the same kind once it is used up.
func _restock(ch: Character, task: Dictionary) -> bool:
	var s: Dictionary = task.stack
	var same := func(x: Dictionary) -> bool: return x.id == s.id and (not has_water(s) or has_water(x))
	if task.id in ["eat", "drink_item"]:
		if int(s.count) > 0 and same.call(s) and (ch.owns(s) or _storage_with(ch, s) != null):
			return true
		var carried := ch.inventory.find(same)
		if not carried.is_empty():
			task.stack = carried.stack
			return true
		for c in [ch.cell] + world.neighbors(ch.cell):
			var storage := world.storage_at(c)
			if storage and world.is_near(ch.cell, c):
				for x in storage.stacks:
					if same.call(x):
						task.stack = x
						return true
		return false
	if ch.owns(s) and int(s.count) > 0:
		return true
	var entry := ch.inventory.find(same)
	if entry.is_empty():
		for storage in _storages_at_hand(ch, ch.cell):
			for i in storage.stacks.size():
				if same.call(storage.stacks[i]):
					var cell := ch.cell
					for c in [ch.cell] + world.neighbors(ch.cell):
						if world.storage_at(c) == storage:
							cell = c
					_take_from_storage(ch, {where = "storage", index = i, stack = storage.stacks[i], cell = cell, storage = storage}, 1)
					entry = ch.inventory.find(same)
					break
			if not entry.is_empty():
				break
	if entry.is_empty():
		return false
	task.stack = entry.stack
	return true


func _carried_sel(ch: Character, stack: Dictionary) -> Dictionary:
	var entry := ch.inventory.find(func(x: Dictionary) -> bool: return is_same(x, stack))
	return {where = "carried", row = entry.get("row", "hands"), index = entry.get("index", 0), stack = stack, cell = ch.cell}


## Called when a task starts: tools move into a hand.
func start(ch: Character, task: Dictionary) -> void:
	var cell: Vector2i = task.get("target", ch.cell)
	if task.get("hands", false):
		_free_hands_for(ch, task)
	match task.get("special", task.id):
		"fill":
			_equip(ch, cell, is_empty_container)
		"boil":
			_equip(ch, cell, _boilable(ch))
		"clean_wound":
			_equip(ch, cell, has_water)
	if task.has("tool"):
		# The tool goes into a hand; a dull or loose one makes the work slower.
		var best := _usable_tool(ch, cell, task.tool)
		if not best.is_empty():
			_equip(ch, cell, func(s: Dictionary) -> bool: return is_same(s, best))
			task.minutes *= tool_slowness(best)
	# Sleep: at night until sunrise; by day until rested, or a few hours when sick.
	if task.id == "sleep":
		var to_rested := (100.0 - float(ch.body.needs.rest)) / Body.SLEEP_GAIN * 60.0
		if not GameClock.is_daylight():
			task.minutes = clampf(GameClock.minutes_to_sunrise(), SLEEP_MIN, SLEEP_MAX)
		elif not ch.body.conditions.is_empty():
			task.minutes = clampf(maxf(to_rested, SICK_SLEEP), SLEEP_MIN, minf(SLEEP_MAX, GameClock.minutes_to_sunrise()))
		else:
			task.minutes = clampf(minf(GameClock.minutes_to_sunrise(), to_rested), SLEEP_MIN, SLEEP_MAX)
	# An injury happens at a moment during the work (it may stop it), not at its end.
	var hurts := []
	for type: String in task.get("injury", {}):
		if _rng.randf() < float(task.injury[type]):
			hurts.append({type = type, at = _rng.randf() * float(task.minutes)})
	task._hurts = hurts


## Ends an action before its time: sleep once the character is rested.
func done_early(ch: Character, task: Dictionary) -> bool:
	# Waking up rested in the day; at night, and when sick, sleep goes on.
	return task.id == "sleep" and float(ch.body.needs.rest) >= 99.5 and GameClock.is_daylight() \
		and ch.body.conditions.is_empty()


## What stops the work right now (docs/design/interruptions.md): {title, text} to ask about,
## {ask = false, text} to just stop with a message, or {} to go on. Each cause asks once, until
## it has gone away (the character remembers what was asked: ch.asked).
func interruption(ch: Character, task: Dictionary, progress: float) -> Dictionary:
	var id: String = task.id
	var doing: String = str(task.get("doing", Data.action(id).get("label", id))).to_lower()
	var go_on := "Go on %s?" % doing
	for hurt: Dictionary in task.get("_hurts", []).duplicate():
		if progress >= float(hurt.at):
			task._hurts.erase(hurt)
			var text := _injure(ch, hurt.type)
			if hurt.type == "deep_wound" or hurt.type in Body.FRACTURES:
				return {title = "Hurt", text = "%s %s" % [text, go_on]}
	var need := ch.body.urgent_need()
	for key: String in ch.asked.keys():
		if key.begins_with("need:") and key != "need:" + need:
			ch.asked.erase(key)
	if not need.is_empty() and id not in NEED_HELPS[need] and not ch.asked.has("need:" + need):
		ch.asked["need:" + need] = true
		return {title = NEED_STOPS[need][0], text = "%s %s" % [NEED_STOPS[need][1], go_on]}
	if Data.action(id).get("target") == "fire_lit":
		var fire := world.object_at(task.target)
		if fire == null or fire.fuel <= 0.0:
			return {ask = false, text = "The fire went out: %s stopped." % doing}
		var key := "fire:%d,%d" % [task.target.x, task.target.y]
		var left := float(task.minutes) - progress
		if world.fire_minutes_left(fire) < left:
			if not ch.asked.has(key):
				ch.asked[key] = true
				return {title = "The fire is low", text = "The fire won't last until you're done: it has about %d min left, the work %d min. %s" % [
					ceili(world.fire_minutes_left(fire)), ceili(left), go_on]}
		else:
			ch.asked.erase(key)
	var out_there: bool = world.terrain_at(ch.cell) == "reef" or (world.place("islet") is Array and ch.cell in world.place("islet"))
	if out_there and world.tide_rising() and world.tide_level() > World.REEF_OPEN_BELOW - 0.25:
		var tide_key := "tide:%d" % floori((GameClock.minutes - World.FIRST_LOW_TIDE) / World.TIDE_PERIOD)
		if not ch.asked.has(tide_key):
			ch.asked[tide_key] = true
			return {title = "The tide is coming in", text = "Soon the reef will be under water, and the way back with it. %s" % go_on}
	if Weather.storm_warning or Weather.storm:
		var storm_key := "storm:%d" % Weather.storm_count
		if not ch.asked.has(storm_key):
			ch.asked[storm_key] = true
			var what := "A storm is coming: the sky darkens and the wind rises." if Weather.storm_warning else "A storm! Wind and heavy rain."
			return {title = "Storm", text = "%s %s" % [what, go_on]}
	if world.shark_near(ch):
		var shark_key := "shark:%d" % floori(GameClock.minutes / 60.0)
		if not ch.asked.has(shark_key):
			ch.asked[shark_key] = true
			ch.knowledge.notice(["danger:shark"])
			var why := " It's after your catch." if world.carries_fresh_catch(ch) else ""
			return {title = "A shark!", text = "A fin cuts the water right next to you.%s %s" % [why, go_on]}
	if id not in ["sleep", "rest"]:
		var hour := GameClock.hour()
		var key := "sunset:%d" % GameClock.day()
		if hour >= GameClock.SUNSET and hour < GameClock.SUNSET + 1.0 and not ch.asked.has(key):
			ch.asked[key] = true
			return {title = "Sunset", text = "It's getting dark. %s" % go_on}
	return {}


## Where half-done work is remembered, so doing it again goes on from there; "" for work that
## doesn't keep its progress.
static func work_key(task: Dictionary) -> String:
	if not (Data.action(task.id).get("resumable", false) or task.has("recipe")):
		return ""
	var at: Vector2i = task.get("target", Vector2i.ZERO)
	return "%s@%d,%d:%s" % [task.get("recipe", task.id), at.x, at.y, task.get("food", "")]


## How much longer work takes with this tool.
static func tool_slowness(s: Dictionary) -> float:
	var def := Data.item(s.id)
	if def.get("tool") != "axe":
		return 1.0
	var slower := 1.0
	if float(s.data.get("sharp", 100.0)) < Data.DULL_BELOW:
		slower += DULL_SLOWER - 1.0
	if float(s.data.get("handle", 100.0)) < Data.LOOSE_BELOW:
		slower += DULL_SLOWER - 1.0
	return slower


## The best tool of a kind carried or at hand that still works (a broken handle doesn't).
func _usable_tool(ch: Character, cell: Vector2i, kind: String) -> Dictionary:
	var best := {}
	var stacks: Array = ch.inventory.entries().map(func(e: Dictionary) -> Dictionary: return e.stack)
	for storage in _storages_at_hand(ch, cell):
		stacks.append_array(storage.stacks)
	for s: Dictionary in stacks:
		var def := Data.item(s.id)
		if def.get("tool") != kind or float(s.data.get("handle", 100.0)) <= 0.0:
			continue
		if best.is_empty() or _better_tool(s, best):
			best = s
	return best


## A tool that catches more, works faster, or is sharper beats another.
static func _better_tool(a: Dictionary, b: Dictionary) -> bool:
	var bonus_a := float(Data.item(a.id).get("catch_bonus", 0.0))
	var bonus_b := float(Data.item(b.id).get("catch_bonus", 0.0))
	if bonus_a != bonus_b:
		return bonus_a > bonus_b
	if tool_slowness(a) != tool_slowness(b):
		return tool_slowness(a) < tool_slowness(b)
	return float(a.data.get("sharp", 100.0)) > float(b.data.get("sharp", 100.0))


## Heavy work dulls the edge and loosens the handle; light work costs nothing.
func _wear_tool(ch: Character, task: Dictionary) -> void:
	var s := _usable_tool(ch, ch.cell, task.tool)
	if s.is_empty():
		return
	var name: String = Data.item(s.id).name.to_lower()
	var wear: Dictionary = task.wear
	var scale := float(Data.item(s.id).get("wear_scale", 1.0))
	var sharp_before := float(s.data.get("sharp", 100.0))
	s.data.sharp = maxf(0.0, sharp_before - float(wear.get("sharp", 0.0)) * scale)
	if sharp_before >= Data.DULL_BELOW and s.data.sharp < Data.DULL_BELOW:
		world.message.emit("The %s is getting %s: sharpen it." % [name, "dull" if task.tool == "axe" else "blunt"])
	if Data.item(s.id).get("handle", false):
		var before := float(s.data.get("handle", 100.0))
		s.data.handle = maxf(0.0, before - float(wear.get("handle", 0.0)))
		if s.data.handle <= 0.0:
			world.message.emit("The %s handle broke! The head is fine: fit a new handle." % name)
		elif before >= Data.LOOSE_BELOW and s.data.handle < Data.LOOSE_BELOW:
			world.message.emit("The %s head is getting loose." % name)
	ch.inventory.changed.emit()


## Called when a task's time is up: applies its effects.
func finish(ch: Character, task: Dictionary) -> void:
	# Building takes materials from all around the site.
	_wide = Data.action(task.id).has("builds")
	_finish(ch, task)
	_wide = false


func _finish(ch: Character, task: Dictionary) -> void:
	var id: String = task.id
	var target_kind: String = Data.action(id).get("target", "")
	# The target may have changed on the way (a fire went out, a tree was cut).
	if target_kind not in ["self", "item", "none", "make", "build"] and id not in cell_actions(task.target):
		world.message.emit("Couldn't do it: it's not there any more.")
		return
	if target_kind != "item":
		var reason := missing(ch, id, task.target)
		if not reason.is_empty():
			world.message.emit("Couldn't do it: %s." % reason)
			return
	ch.body.spend(task.get("costs", {}))
	for item: String in task.get("gives", {}):
		_give_from_work(ch, task, Data.stack(item, int(task.gives[item])))
	if task.has("wear"):
		_wear_tool(ch, task)
	match task.get("special", id):
		"observe":
			world.observed.emit(world.describe(task.target), world.observe(task.target))
			ch.knowledge.notice(world.codex_keys(task.target))
		"chop_palm":
			var palm := world.object_at(task.target)
			var coconuts := palm.coconuts if palm else 0
			world.remove_object(task.target)
			world.drop(task.target, Data.stack("logs", 1))
			world.drop(task.target, Data.stack("leaves", 6))
			world.drop(task.target, Data.stack("coconut", coconuts))
			world.message.emit("The palm is down: a log, leaves%s." % (" and its coconuts" if coconuts > 0 else ""))
		"climb":
			var palm := world.object_at(task.target)
			var n := mini(CLIMB_COCONUTS, palm.coconuts) if palm else 0
			if n > 0:
				_made(ch, id)
				palm.coconuts -= n
				world.drop(task.target, Data.stack("coconut", n))
				world.message.emit("You climbed up with the rope around your feet. %d coconuts thud to the ground." % n)
		"gather_food":
			# Reaching into the rocks at night where a sea snake rests.
			if world.sea_snake_rests(task.target) and _rng.randf() < SEA_SNAKE_BITE:
				ch.body.add_condition("poisoned", ["left arm", "right arm"][_rng.randi() % 2])
				world.message.emit("A sea snake! Its bite burns. You disturbed it in the rocks.")
				ch.knowledge.notice(["danger:sea_snake"])
			var n := world.take_resource(task.target, task.resource, int(task.take))
			if n > 0:
				_give_from_work(ch, task, Data.stack(task.item, n))
		"spear_fish":
			_spear_fish(ch, task.target)
		"scoop":
			_scoop(ch, task.target)
		"restore_blade":
			if ch.inventory.take("rusty_blade", 1) > 0:
				_give(ch, Data.stack("skate_blade", 1))
				world.message.emit("Scrubbed with sand and ground on a stone, the old blade shines again: a fine knife.")
		"open_coconut":
			_open_coconut(ch, task.stack)
		"twist_rope":
			if ch.owns(task.stack) and int(task.stack.count) >= ROPE_HUSKS:
				task.stack.count -= ROPE_HUSKS - 1
				ch.use_one(task.stack)
				_made(ch, id)
				_give(ch, Data.stack("rope"))
				world.message.emit("A piece of rope, twisted from husk fibre.")
		"tear_strips":
			if ch.owns(task.stack):
				var n := int(Data.item(task.stack.id).tears_to)
				ch.use_one(task.stack)
				_made(ch, id)
				_give(ch, Data.stack("cloth_strips", n))
				world.message.emit("Torn into %d strips: bandages, ties, wraps." % n)
		"tie_bag":
			if ch.owns(task.stack):
				ch.use_one(task.stack)
				_made(ch, id)
				var bag := Data.stack(Data.item(task.stack.id).ties_to)
				if ch.inventory.worn.get("shoulder") == null:
					world.drop_all(ch.cell, ch.inventory.wear(bag))
					world.message.emit("Knotted into a bundle and slung over the shoulder. Your hands are free.")
				else:
					_give(ch, bag)
		"make_wraps":
			if ch.owns(task.stack) and int(task.stack.count) >= WRAP_STRIPS:
				task.stack.count -= WRAP_STRIPS - 1
				ch.use_one(task.stack)
				_made(ch, id)
				_put_on_feet(ch, Data.stack("foot_wraps"))
		"weave_sandals":
			if ch.owns(task.stack) and int(task.stack.count) >= SANDAL_LEAVES:
				task.stack.count -= SANDAL_LEAVES - 1
				ch.use_one(task.stack)
				_made(ch, id)
				_put_on_feet(ch, Data.stack("palm_sandals"))
		"make":
			_make(ch, task.recipe)
		"knap_stone":
			if ch.owns(task.stack) and int(task.stack.count) >= 2:
				ch.use_one(task.stack)
				_made(ch, id)
				_give(ch, Data.stack("sharp_stone"))
				world.message.emit("A sharp flake of stone: it cuts.")
		"break_shard":
			if ch.owns(task.stack):
				_made(ch, id)
				_give(ch, Data.stack("aluminium_shard"))
				world.message.emit("A shard of aluminium with a sharp edge.")
		"sharpen":
			if ch.owns(task.stack):
				task.stack.data.sharp = 100.0
				ch.inventory.changed.emit()
				world.message.emit("Sharp again.")
		"new_handle":
			if ch.owns(task.stack) and _consume(ch, ch.cell, "branches", 1) and _use_lashing(ch):
				task.stack.data.handle = 100.0
				ch.inventory.changed.emit()
				world.message.emit("A new handle, lashed tight.")
		"chop":
			world.remove_object(task.target)
			world.drop(task.target, Data.stack("logs", 2))
			world.drop(task.target, Data.stack("branches", 5))
			world.message.emit("The tree is down. Logs and branches lie where it fell.")
		"split":
			if _consume(ch, task.target, "logs", 1):
				_give(ch, Data.stack("firewood", FIREWOOD_PER_LOG))
				world.message.emit("The log is split into firewood.")
		"drink_source":
			_drink(ch, task.water, 25.0)
			if world.terrain_at(task.target) == "fresh_water":
				world.pool_water = maxf(0.0, world.pool_water - World.POOL_DRINK)
		"fill":
			# Every empty container carried gets filled (from the pool, as far as it goes).
			var from_pool := world.terrain_at(task.target) == "fresh_water"
			for entry: Dictionary in ch.inventory.entries():
				if is_empty_container(entry.stack):
					var need := float(Data.item(entry.stack.id).capacity)
					if from_pool and world.pool_water < need:
						continue
					if from_pool:
						world.pool_water -= need
					entry.stack.data.water = task.water
			ch.inventory.changed.emit()
		"open_window":
			var obj := world.object_at(task.target)
			if obj:
				ch.note("opened_" + obj.type)
			world.window_requested.emit(task.target)
		"pick_up":
			_pick_up(ch, task.target)
		"drag_object":
			_drag_object(ch, task.target)
		"build_fireplace":
			world.set_fire_stage(world.add_object("fireplace", task.target), "fire")
			world.message.emit("A spot cleared down to bare ground. Now light a fire there.")
		"upgrade_campfire":
			var fire := world.object_at(task.target)
			if fire and _consume(ch, task.target, "stones", CAMPFIRE_STONES):
				_consume(ch, task.target, "firewood", CAMPFIRE_FIREWOOD, is_burnable)
				world.set_fire_stage(fire, "campfire")
				world.light_fire(fire, CAMPFIRE_FIREWOOD * float(Data.item("firewood").fuel_minutes))
				world.message.emit("A ring of stones and more wood: a proper campfire. It holds much more now.")
		"upgrade_bonfire":
			var fire := world.object_at(task.target)
			if fire and _consume(ch, task.target, "logs", BONFIRE_LOGS):
				world.set_fire_stage(fire, "bonfire")
				fire.fuel = world.max_fuel(fire)
				world.update_fire(fire)
				world.message.emit("The logs catch with a roar: a huge bonfire, bright and hot. It eats wood fast.")
		"draw":
			world.add_drawing(task.target, Data.action(id).shape)
			world.message.emit("Lines in the sand, drawn with a stick. Faint, but there.")
		"make_bolder":
			_make_bolder(ch, task.target)
		"build_raft":
			world.add_raft(task.target)
			world.message.emit("A raft site, right by the sea. Now logs and rope for the deck.")
		"raft_deck":
			_raft_deck(ch, task.target)
		"raft_sail":
			var raft := world.object_at(task.target)
			if raft and _consume(ch, task.target, "logs", 1) and _consume(ch, task.target, "pandanus_sail", 1):
				_consume_ropes(ch, task.target, 1)
				raft.data.sail = true
				world.update_raft_look(raft)
				world.message.emit("The mast stands, and the sail is lashed to it.")
		"raft_oar":
			var raft := world.object_at(task.target)
			if raft and _consume(ch, task.target, "branches", 1) and _consume(ch, task.target, "firewood", 1):
				_consume_ropes(ch, task.target, 1)
				raft.data.oar = true
				world.update_raft_look(raft)
				world.message.emit("A steering oar, lashed at the stern.")
		"raft_roof":
			var raft := world.object_at(task.target)
			var roof := "leaves" if _available(ch, task.target, "leaves") >= LEAN_TO_LEAVES else "aluminium_sheet"
			if raft and _consume(ch, task.target, "branches", RAFT_ROOF_BRANCHES) \
					and _consume(ch, task.target, roof, LEAN_TO_LEAVES if roof == "leaves" else 1):
				raft.roof = roof
				world.update_raft_look(raft)
				world.message.emit("A roof against the sun." + (" The metal will catch rain at sea, too." if roof == "aluminium_sheet" else ""))
		"set_sail":
			_set_sail(ch, task.target)
		"take_apart_sign":
			var sign := world.object_at(task.target)
			if sign:
				var stones := int(sign.data.get("stones", 0))
				var logs := int(sign.data.get("logs", 0))
				world.remove_object(task.target)
				world.drop(task.target, Data.stack("stones", stones))
				for i in logs:
					world.drop(task.target, Data.stack("logs", 1))
				world.message.emit("The sign is taken apart: its stones and logs lie on the sand.")
		"wipe_drawing":
			world.remove_object(task.target)
		"green_leaves":
			var fire := world.object_at(task.target)
			if fire and _consume(ch, task.target, "leaves", SMOKE_LEAVES, is_green):
				fire.data.smoke_until = GameClock.minutes + World.SMOKE_MINUTES
				world.update_fire(fire)
				world.message.emit("The green leaves smoulder: thick white smoke rises high into the sky.")
		"build_lean_to":
			var roof := "leaves" if _available(ch, task.target, "leaves") >= LEAN_TO_LEAVES else "aluminium_sheet"
			_consume(ch, task.target, "logs", 1)
			_consume(ch, task.target, "branches", LEAN_TO_BRANCHES)
			_consume(ch, task.target, roof, LEAN_TO_LEAVES if roof == "leaves" else 1)
			world.build_lean_to(task.target, roof)
			_made(ch, id)
			world.message.emit("A lean-to! Shelter from rain and sun, and a dry place for your things.")
		"build_hut":
			var roof := _hut_roof(ch, task.target)
			_consume(ch, task.target, "logs", HUT_LOGS)
			_consume(ch, task.target, "branches", HUT_BRANCHES)
			_consume_ropes(ch, task.target, HUT_ROPES)
			_consume_hut_leaves(ch, task.target, HUT_LEAVES if roof == "leaves" else HUT_LEAVES_WITH_SHEET)
			if roof == "aluminium_sheet":
				_consume(ch, task.target, "aluminium_sheet", 1)
			world.build_hut(task.target, roof)
			_made(ch, id)
			world.message.emit("A raised hut! A dry floor off the ground, walls and a thick roof.")
		"upgrade_hut":
			var shelter := world.object_at(task.target)
			if shelter and shelter.type == "lean_to":
				_consume(ch, task.target, "logs", HUT_LOGS - 1)
				_consume(ch, task.target, "branches", HUT_BRANCHES - LEAN_TO_BRANCHES)
				_consume_ropes(ch, task.target, HUT_ROPES)
				_consume_hut_leaves(ch, task.target, HUT_UPGRADE_LEAVES)
				world.build_hut(task.target, shelter.roof)
				_made(ch, "build_hut")
				world.message.emit("The lean-to is now a raised hut, and everything in it is still there.")
		"repair":
			var shelter := world.shelter_at(task.target)
			var material := "leaves" if _available(ch, task.target, "leaves") >= REPAIR_ITEMS else "branches"
			if shelter and _consume(ch, task.target, material, REPAIR_ITEMS):
				shelter.durability = minf(100.0, shelter.durability + REPAIR_AMOUNT)
				world.message.emit("The %s is in better shape." % World.SHELTER_NAMES[shelter.type].to_lower())
		"bedding":
			var shelter := world.shelter_at(task.target)
			var bed: Dictionary = World.BEDDING[task.bedding]
			if shelter and _consume(ch, task.target, bed.item, int(bed.count), is_dry):
				shelter.bedding = task.bedding
				shelter.bedding_left = 100.0
				world.message.emit("A bed of %s: you'll rest better." % ("soft grass" if task.bedding == "grass" else "leaves"))
		"light_fire":
			_light_fire(ch, task.target)
		"fuel":
			var fuel: String = task.fuel
			# Dry wood first; damp wood burns shorter.
			var minutes := float(Data.item(fuel).fuel_minutes)
			if _consume(ch, task.target, fuel, 1, is_dry):
				world.light_fire(world.object_at(task.target), minutes)
			elif _consume(ch, task.target, fuel, 1, is_burnable):
				world.light_fire(world.object_at(task.target), minutes * DAMP_FUEL)
				world.message.emit("The damp wood hisses and smokes, but it burns.")
		"boil":
			_boil(ch)
		"brew_tea":
			var pot := ch.inventory.find(_brewable(ch))
			if not pot.is_empty() and _consume(ch, task.target, "ginger", 1):
				pot.stack.data.water = "ginger_tea"
				_made(ch, id)
				ch.inventory.changed.emit()
				world.message.emit("The water turns golden and smells of ginger.")
		"salvage":
			var engine := world.object_at(task.target)
			if engine and not engine.used:
				engine.used = true
				_give(ch, Data.stack("cable", 2))
				world.drop(task.target, Data.stack("aluminium_sheet", 1))
				world.message.emit("You pry loose wires and a sheet of old metal. The rest is rusted solid.")
			else:
				world.message.emit("Nothing more comes off: the rest is rusted solid.")
		"papyrus":
			var statue := world.object_at(task.target)
			if statue and not statue.used:
				statue.used = true
				_give(ch, Data.stack("papyrus", 1))
				world.message.emit("The stone fingers let go of the papyrus easily, as if they had been waiting.")
		"hatch":
			world.message.emit("It won't budge: rusted shut. 4 8 15 16 23 42... someone has been counting something.")
		"dig_x":
			world.remove_object(task.target)
			world.drop(task.target, Data.stack("coconut", 1))
			world.message.emit("Under the X, wrapped in old sailcloth: a single coconut. Very funny.")
		"staves":
			var barrels := world.object_at(task.target)
			if barrels and not barrels.used:
				barrels.used = true
				_give(ch, Data.stack("firewood", 2))
				world.message.emit("A few staves are still good to burn. Why is the rum gone?")
			else:
				world.message.emit("Only ash and charcoal left.")
		"soak":
			var sting := ch.body.find("poisoned")
			if not sting.is_empty():
				sting.severity = maxf(0.0, float(sting.severity) - SOAK_EASES)
				ch.body.conditions_changed.emit()
				world.message.emit("The heat eases the pain: hot water breaks the venom down.")
		"stone_boil":
			var stacks: Array = ch.inventory.entries().map(func(e: Dictionary) -> Dictionary: return e.stack)
			for storage in _storages_at_hand(ch, task.target):
				stacks.append_array(storage.stacks)
			var boiled := 0
			for s: Dictionary in stacks:
				if _untreated(s):
					s.data.water = "boiled"
					boiled += 1
			if boiled > 0:
				_made(ch, id)
				ch.inventory.changed.emit()
				world.message.emit("The hot stones hiss: the water boils. Safe to drink.")
		"smoke":
			var n := 0
			for fish: String in ["raw_fish", "cooked_fish"]:
				var have := _available(ch, task.target, fish)
				if have > 0 and _consume(ch, task.target, fish, have):
					n += have
			if n > 0 and _consume(ch, task.target, "branches", SMOKE_BRANCHES):
				_made(ch, id)
				_give(ch, Data.stack("smoked_fish", n))
				world.message.emit("Smoked fish: it will keep for days.")
		"build_catcher":
			var roof := "leaves" if _available(ch, task.target, "leaves") >= CATCHER_LEAVES else "aluminium_sheet"
			if _consume(ch, task.target, "branches", CATCHER_BRANCHES) \
					and _consume(ch, task.target, roof, CATCHER_LEAVES if roof == "leaves" else 1):
				world.add_object("rain_catcher", task.target)
				_made(ch, id)
				world.message.emit("A rain catcher. When it rains, it will fill.")
		"drink_catcher":
			var catcher := world.object_at(task.target)
			if catcher:
				var amount := minf(CATCHER_DRINK, catcher.water)
				catcher.water -= amount
				_drink(ch, "rain", amount)
		"fill_catcher":
			var catcher := world.object_at(task.target)
			for entry: Dictionary in ch.inventory.entries():
				var cap := float(Data.item(entry.stack.id).get("capacity", 0.0))
				if catcher and is_empty_container(entry.stack) and catcher.water >= cap:
					catcher.water -= cap
					entry.stack.data.water = "rain"
			ch.inventory.changed.emit()
		"cook":
			# All raw food of one kind at hand cooks together: the kind chosen, or the first found.
			var raw: String = task.get("food", "")
			if raw.is_empty() or _available(ch, task.target, raw) <= 0:
				raw = _raw_food(ch, task.target)
			var n := _available(ch, task.target, raw) if not raw.is_empty() else 0
			if n > 0 and _consume(ch, task.target, raw, n):
				_give(ch, Data.stack(Data.item(raw).cooks_to, n))
		"clean_wound":
			_clean_wound(ch)
		"bandage":
			_bandage(ch, task.target)
		"splint":
			_splint(ch, task.target)
		"eat":
			_eat(ch, task.stack)
		"drink_item":
			_drink_item(ch, task.stack)
		"focus_sunlight":
			_focus_sunlight(ch)


# --- Item actions (the inventory window) ------------------------------------

## Buttons for a selected item. sel: {where: carried / worn / storage, stack, row, index, slot, cell}
func item_actions(ch: Character, sel: Dictionary) -> Array:
	var s: Dictionary = sel.stack
	var def := Data.item(s.id)
	var result := []
	match sel.where:
		"carried":
			if def.has("eat"):
				result.append(_option("eat", "Eat", "food"))
			if def.has("drink") or has_water(s):
				result.append(_option("drink_item", "Drink", "drink"))
			if def.has("wear"):
				result.append(_option("put_on", "Put on", def.icon))
			if def.has("opens_to"):
				result.append(_option("open_coconut", "Open", "stones", [_need("resource", _has_edge(ch), "A stone", "needs a stone")]))
			if def.has("tears_to"):
				result.append(_option("tear_strips", "Tear into strips", "strips"))
			if s.id == "husk":
				result.append(_option("twist_rope", "Twist into rope", "rope", [_count_need(s, ROPE_HUSKS)]))
			if s.id == "stones":
				result.append(_option("knap_stone", "Knap a sharp edge", "sharp_stone", [_count_need(s, 2)]))
			if s.id == "aluminium_sheet":
				result.append(_option("break_shard", "Break off a shard", "shard"))
			if def.has("tool") and float(s.data.get("sharp", 100.0)) < 100.0:
				var with_stone: bool = def.tool == "axe"
				var can := _available(ch, ch.cell, "stones") > 0 if with_stone else _has_blade(ch)
				var tool := "A stone" if with_stone else "A sharp edge"
				result.append(_option("sharpen", "Sharpen", "stones", [_need("resource", can, tool, "needs " + tool.to_lower())]))
			if def.get("handle", false) and float(s.data.get("handle", 100.0)) < 100.0:
				result.append(_option("new_handle", "New handle", "branches", [
					_need("resource", _available(ch, ch.cell, "branches") > 0, "A branch", "needs a branch"),
					_need("resource", _has_lashing(ch), "Rope or 2 cloth strips", "needs rope or 2 cloth strips")]))
			if def.has("ties_to"):
				result.append(_option("tie_bag", "Tie into a bag", "bundle"))
			if def.has("unties_to"):
				result.append(_option("untie", "Untie", def.unties_to))
			if s.id == "cloth_strips":
				result.append(_option("make_wraps", "Wrap your feet", "wraps", [_count_need(s, WRAP_STRIPS)]))
			if s.id == "leaves":
				result.append(_option("weave_sandals", "Weave sandals", "sandals", [_count_need(s, SANDAL_LEAVES)]))
			if s.id == "glasses" and _sun_fire_possible(ch):
				result.append(_option("focus_sunlight", "Focus sunlight", "glasses"))
			if s.data.has("battery"):
				var on: bool = s.data.get("on", true)
				result.append(_option("phone_off" if on else "phone_on", "Turn off" if on else "Turn on", "phone"))
				if on:
					result.append(_option("read_messages", "Messages", "phone",
						[_need("condition", float(s.data.get("battery", 0.0)) > 0.0, "Battery", "the battery is flat")]))
					var light: bool = s.data.get("light", false)
					result.append(_option("flashlight_off" if light else "flashlight_on",
						"Flashlight off" if light else "Flashlight on", "phone"))
			if s.id == "blanket":
				result.append(_option("wrap_blanket", "Wrap up", "blanket"))
			if s.id == "rusty_blade":
				result.append(_option("restore_blade", "Clean and sharpen", "stones",
					[_need("resource", _available(ch, ch.cell, "stones") > 0, "A stone", "needs a stone")]))
			if s.id == "bottle_map":
				result.append(_option("read_map", "Read the map", "look"))
			if s.id == "papyrus":
				result.append(_option("read_papyrus", "Read", "look"))
			if s.id == "coconut_telephone":
				result.append(_option("use_telephone", "Speak into it", "telephone"))
			if s.id == "torch" and float(s.data.get("lit", 0.0)) <= 0.0:
				result.append(_option("light_torch", "Light", "fire",
					[_need("condition", world.lit_fire_near(ch.cell) != null, "A fire next to you", "needs a fire next to you")]))
			var place: Storage = world.storage_at(sel.cell) if sel.has("cell") else null
			if place and world.object_at(sel.cell) and world.object_at(sel.cell).storage == place:
				result.append(_option("put_in", "Put inside", "bag"))
			if int(s.count) >= 2 and sel.row != "dragged":
				var room := ch.inventory.split_slot(sel.row, sel.index) >= 0
				result.append(_option("split", "Split", def.icon, [_need("condition", room, "A free slot", "no free slot")]))
			if sel.row == "hands" and Data.item(s.id).get("size", "medium") in ["tiny", "small"]:
				result.append(_option("put_away", "Put away", "bag", [_need("condition", can_put_away(ch, s), "Room in pockets or bag", "no room in pockets or bag")]))
			elif sel.row in ["pockets", "bag"]:
				result.append(_option("hold", "Hold", "hand", [_need("condition", ch.inventory.usable_hands() > 0, "A free hand", "no free hand")]))
			if sel.row == "dragged":
				result.append(_option("release", "Let go", "hand"))
			else:
				result.append(_option("drop", "Drop", "hand"))
		"worn":
			result.append(_option("take_off", "Take off", def.icon))
			if s.id == "glasses" and _sun_fire_possible(ch):
				result.append(_option("focus_sunlight", "Focus sunlight", "glasses"))
		"storage":
			var reachable := world.is_near(ch.cell, sel.cell)
			var reach := _need("condition", reachable, "Within reach", "too far away")
			if def.has("eat"):
				result.append(_option("eat", "Eat", "food", [reach]))
			if def.has("drink") or has_water(s):
				result.append(_option("drink_item", "Drink", "drink", [reach]))
			if def.has("wear"):
				result.append(_option("put_on", "Put on", def.icon, [reach]))
			if def.has("opens_to"):
				result.append(_option("open_coconut", "Open", "stones", [_need("resource", _has_edge(ch), "A stone", "needs a stone"), reach]))
			result.append(_option("take", "Take", "hand", [reach]))
			var pile := world.pile_at(sel.cell)
			if s.id == "logs" and pile and sel.get("storage", pile.storage) == pile.storage:
				var needs := [reach]
				needs.append_array(requirements(ch, "split_log", sel.cell))
				result.append(_option("split_log", "Split into firewood", "axe", needs))
			if int(s.count) >= 2:
				var storage: Storage = sel.get("storage", world.storage_at(sel.cell))
				var space := _need("condition", reachable and storage.can_split(sel.index), "Free space", "no free space")
				result.append(_option("split", "Split", def.icon, [reach, space]))
	return result.filter(func(o: Dictionary) -> bool: return _known(ch, o.id))


## Splits a stack where it lies: `n` of it become a second stack beside it.
func split(ch: Character, sel: Dictionary, n: int) -> bool:
	match sel.where:
		"carried":
			return ch.inventory.split(sel.row, sel.index, n)
		"storage":
			var storage: Storage = sel.get("storage", world.storage_at(sel.cell))
			return storage != null and storage.split(sel.index, n)
	return false


## Does an item action. Returns a task to run if it takes time, else {} (done at once).
func item_action(ch: Character, id: String, sel: Dictionary, amount := -1) -> Dictionary:
	# Work done on the pile itself, from the storage view.
	if id == "split_log":
		return make_task(id, sel.cell)
	# Eating and drinking straight from storage at hand, whatever the hands hold.
	if sel.where == "storage" and id in ["eat", "drink_item"]:
		return make_item_task(id, sel.stack, ch.cell)
	# Using something else kept in storage: take one into the hands first, then use it from there.
	if sel.where == "storage" and id != "take":
		var stack := _take_from_storage(ch, sel, 1)
		if stack.is_empty():
			return {}
		var entry := ch.inventory.find(func(s: Dictionary) -> bool: return is_same(s, stack))
		sel = {where = "carried", row = entry.row, index = entry.index, stack = stack, cell = sel.cell}
	match id:
		"read_map":
			_read_map(ch, sel.stack)
		"read_papyrus":
			_read_papyrus(ch)
		"read_messages":
			# The screen on for a while: a little battery.
			sel.stack.data.battery = maxf(0.0, float(sel.stack.data.get("battery", 0.0)) - MESSAGES_BATTERY)
			ch.inventory.changed.emit()
			world.messages_requested.emit()
		"use_telephone":
			world.message.emit("You speak into the shell. Nobody answers. The stone swallow on the statue tilts its head.")
		"eat", "drink_item", "focus_sunlight", "open_coconut", "restore_blade", "wrap_blanket", "twist_rope", "knap_stone", "break_shard", "sharpen", "new_handle", "tear_strips", "tie_bag", "make_wraps", "weave_sandals":
			return make_item_task(id, sel.stack, ch.cell)
		"untie":
			var s := ch.inventory.remove_at(sel.row, sel.index)
			_give(ch, Data.stack(Data.item(s.id).unties_to, 1, {wet = s.data.wet} if s.data.has("wet") else {}))
		"drop":
			world.drop(ch.cell, _part_of(ch, sel, amount))
		"put_away":
			var s := ch.inventory.remove_at(sel.row, sel.index)
			var left := ch.inventory.stash(s)
			if left.count > 0:
				_give(ch, left)
		"hold":
			world.drop_all(ch.cell, ch.inventory.hold(sel.row, sel.index))
		"phone_off":
			sel.stack.data.on = false
			sel.stack.data.light = false
			ch.inventory.changed.emit()
		"flashlight_on", "flashlight_off":
			sel.stack.data.light = id == "flashlight_on"
			ch.inventory.changed.emit()
			world.update_sight()
		"light_torch":
			# One torch of the stack is lit (it goes into a hand if it isn't in one).
			var torch: Dictionary = sel.stack
			if int(torch.count) > 1:
				torch = _part_of(ch, sel, 1)
				_give(ch, torch)
			torch.data.lit = float(Data.item("torch").burns_minutes)
			world.message.emit("The torch catches: about an hour of light.")
			ch.inventory.changed.emit()
			world.update_sight()
		"phone_on":
			if float(sel.stack.data.get("battery", 0.0)) <= 0.0:
				sel.stack.data.tried_empty = true
				world.message.emit("The phone won't turn on: the battery is empty.")
			else:
				sel.stack.data.on = true
			ch.inventory.changed.emit()
		"release":
			_release(ch, sel)
		"put_on":
			var s := ch.inventory.remove_at(sel.row, sel.index)
			world.drop_all(ch.cell, ch.inventory.wear(s))
		"take_off":
			world.drop_all(ch.cell, ch.inventory.take_off(sel.slot))
		"put_in":
			var s := _part_of(ch, sel, amount)
			var left := world.storage_at(sel.cell).add(s)
			if left.count > 0:
				_give(ch, left)
				world.message.emit("It's full.")
		"take":
			_take_from_storage(ch, sel, amount if amount > 0 else int(sel.stack.count))
	return {}


## Whether a dragged thing could go there (for lighting up cells while dragging).
func can_drop(ch: Character, from: Dictionary, to: Dictionary) -> bool:
	var s: Dictionary = from.stack
	if to.has("storage"):
		return from.where == "carried" and world.is_near(ch.cell, to.cell)
	if from.where == "storage":
		if not world.is_near(ch.cell, from.cell):
			return false
		# From storage a pocket takes one small thing, the hands an armful.
		var size: String = Data.item(s.id).get("size", "medium")
		var probe := Data.stack(s.id, 1 if to.row == "pockets" and size == "small" else mini(int(s.count), Data.max_stack(s.id)), s.data)
		return ch.inventory.fits_slot(probe, to.row, to.index)
	# Between carried slots: try the move (merge, place or swap) on a copy of the inventory.
	var trial := Inventory.new()
	trial.slots = ch.inventory.slots.duplicate(true)
	trial.worn = ch.inventory.worn.duplicate(true)
	trial.blocked_hands = ch.inventory.blocked_hands
	return trial.move(from.row, from.index, to.row, to.index)


## Drag and drop in the inventory window: `from` is a selection (carried or in storage), `to`
## a carried slot {row, index} or a storage {storage, cell}. Returns false if it can't go there.
func drag_item(ch: Character, from: Dictionary, to: Dictionary) -> bool:
	var s: Dictionary = from.stack
	if to.has("storage"):
		if from.where != "carried" or not world.is_near(ch.cell, to.cell):
			return false
		var item := ch.inventory.remove_at(from.row, from.index)
		var left: Dictionary = to.storage.add(item)
		if left.count > 0:
			if not ch.inventory.put_at(left, from.row, from.index):
				_give(ch, left)
			world.message.emit("It's full.")
		ch.inventory.normalize()
		ch.inventory.changed.emit()
		return true
	if from.where == "carried":
		var moved: bool = ch.inventory.move(from.row, from.index, to.row, to.index)
		ch.inventory.normalize()
		return moved
	# From storage into a slot: as much as that slot takes; what lay there goes into the storage.
	if not world.is_near(ch.cell, from.cell):
		world.message.emit("Too far away.")
		return false
	var storage: Storage = from.get("storage", world.storage_at(from.cell))
	var amount := int(s.count)
	if to.row == "pockets" and Data.item(s.id).get("size") == "small":
		amount = 1
	amount = mini(amount, Data.max_stack(s.id))
	var item := storage.take_at(from.index, amount)
	var target = ch.inventory.slots[to.row][to.index]
	if target is String:
		target = ch.inventory.slots.hands[0]
	if target is Dictionary and Data.stackable(target, item):
		var room := Data.max_stack(item.id) - int(target.count)
		var n := mini(room, int(item.count))
		var grown := Data.stack(target.id, int(target.count) + n, target.data)
		var where := ch.inventory.find(func(x: Dictionary) -> bool: return is_same(x, target))
		ch.inventory.remove_at(where.row, where.index)
		if ch.inventory.put_at(grown, where.row, where.index):
			item.count -= n
		else:
			ch.inventory.put_at(target, where.row, where.index)
	elif target is Dictionary:
		var where := ch.inventory.find(func(x: Dictionary) -> bool: return is_same(x, target))
		ch.inventory.remove_at(where.row, where.index)
		if ch.inventory.put_at(item, to.row, where.index if to.row == "hands" else to.index):
			world.drop(ch.cell, storage.add(target))
			item = {}
		else:
			ch.inventory.put_at(target, where.row, where.index)
	elif ch.inventory.put_at(item, to.row, to.index):
		item = {}
	if not item.is_empty() and int(item.count) > 0:
		world.drop(ch.cell, storage.add(item))
	ch.inventory.changed.emit()
	return true


## Takes `amount` of a carried stack out of the inventory (all of it when amount is -1).
func _part_of(ch: Character, sel: Dictionary, amount: int) -> Dictionary:
	var s: Dictionary = sel.stack
	if amount <= 0 or amount >= int(s.count):
		return ch.inventory.remove_at(sel.row, sel.index)
	s.count -= amount
	ch.inventory.normalize()
	ch.inventory.changed.emit()
	return Data.stack(s.id, amount, s.data)


## Whether a carried stack in the hands would fit into pockets or the bag.
func can_put_away(ch: Character, stack: Dictionary) -> bool:
	var trial := Inventory.new()
	trial.slots = ch.inventory.slots.duplicate(true)
	trial.worn = ch.inventory.worn.duplicate(true)
	return trial.stash(stack.duplicate(true)).count <= 0


# --- Helpers ----------------------------------------------------------------

## An item action: enabled when everything it needs is met; reason is the first thing missing.
func _option(id: String, label: String, icon: String, needs := []) -> Dictionary:
	var reason := ""
	for need: Dictionary in needs:
		if not need.ok:
			reason = need.why
			break
	return {id = id, label = label, tool = icon, enabled = reason.is_empty(), reason = reason, needs = needs}


static func _need(kind: String, ok: bool, label: String, why: String) -> Dictionary:
	return {kind = kind, ok = ok, label = label, why = why}


## So many of the selected stack: "Husks 1/2".
static func _count_need(s: Dictionary, count: int) -> Dictionary:
	var name: String = Data.item(s.id).name
	return _need("resource", int(s.count) >= count, "%s %d/%d" % [name, mini(int(s.count), count), count],
		"needs %d %s" % [count, name.to_lower()])


## Storage at hand: piles and storage (the crate, the suitcase, the lean-to) on the
## character's own hex and on the hex the action is done to. Not the other hexes around.
func _storages_at_hand(ch: Character, cell: Vector2i) -> Array[Storage]:
	var result: Array[Storage] = []
	# Planning work on a hex further away: the pile underfoot stays here, so it doesn't count.
	# Only what lies where the character stands, and a construction's own storage when working
	# at it (docs/design/ui.md); building takes from all around the site.
	var cells: Array[Vector2i] = [ch.cell]
	if _wide:
		cells = [cell]
		cells.append_array(world.neighbors(cell))
	elif cell != ch.cell and world.is_construction(cell):
		cells.append(cell)
	for c in cells:
		var obj := world.object_at(c)
		var pile := world.pile_at(c)
		for storage: Storage in [obj.storage if obj else null, pile.storage if pile else null]:
			if storage and storage not in result:
				result.append(storage)
	return result


func _available(ch: Character, cell: Vector2i, id: String, filter := Callable()) -> int:
	var n := ch.inventory.count(id, filter)
	for storage in _storages_at_hand(ch, cell):
		n += storage.count(id, filter)
	return n


## Something matching the filter is carried or within reach.
func _has(ch: Character, cell: Vector2i, filter: Callable) -> bool:
	if not ch.inventory.find(filter).is_empty():
		return true
	for storage in _storages_at_hand(ch, cell):
		for s in storage.stacks:
			if filter.call(s):
				return true
	return false


## Takes materials from what the character carries first, then from storage within reach.
func _consume(ch: Character, cell: Vector2i, id: String, amount: int, filter := Callable()) -> bool:
	if _available(ch, cell, id, filter) < amount:
		return false
	var left := amount - ch.inventory.take(id, amount, filter)
	for storage in _storages_at_hand(ch, cell):
		if left > 0:
			left -= storage.take(id, left, filter)
	return true


## Takes up to `amount` from a stack in storage into the hands, making room as needed.
## Returns the stack now carried, or {} if there was no room.
func _take_from_storage(ch: Character, sel: Dictionary, amount: int) -> Dictionary:
	var storage: Storage = sel.get("storage", world.storage_at(sel.cell))
	if storage == null or sel.index >= storage.stacks.size():
		return {}
	var item := storage.take_at(sel.index, amount)
	var result := ch.inventory.take_into_hands(item)
	for s: Dictionary in result.dropped:
		_put_down(ch, s)
	if result.left.count > 0:
		storage.add(result.left)
	if result.left.count >= item.count:
		world.message.emit("No room: your hands are full and nothing fits in your pockets.")
		return {}
	var entry := ch.inventory.find(func(s: Dictionary) -> bool: return Data.stackable(s, item))
	return entry.get("stack", {})


func _give(ch: Character, item: Dictionary) -> void:
	var left := ch.inventory.add(item)
	if left.count > 0:
		world.drop(ch.cell, left)
		world.message.emit("Hands full: %s left on the ground." % Data.stack_name(left))


## Brings a tool into a hand: from the pockets or bag, or from storage within reach.
func _equip(ch: Character, cell: Vector2i, filter: Callable) -> void:
	var entry := ch.inventory.find(filter)
	if not entry.is_empty():
		world.drop_all(ch.cell, ch.inventory.bring_to_hand(entry.row, entry.index))
		return
	for storage in _storages_at_hand(ch, cell):
		for i in storage.stacks.size():
			if not filter.call(storage.stacks[i]):
				continue
			var item := storage.take_at(i, 1)
			var result := ch.inventory.take_into_hands(item)
			for s: Dictionary in result.dropped:
				_put_down(ch, s)
			if result.left.count > 0:
				storage.add(result.left)
				world.message.emit("No room in your hands for the %s." % Data.item(item.id).name.to_lower())
			return


## Every kind of raw food at hand, with how much: {id: count}.
func raw_foods(ch: Character, cell: Vector2i) -> Dictionary:
	var result := {}
	for id: String in Data.items:
		if Data.item(id).get("raw", false):
			var n := _available(ch, cell, id)
			if n > 0:
				result[id] = n
	return result


## How many of the item an action shows in the menu ("Branches (4)") are at hand; -1 if none shown.
func shown_count(ch: Character, id: String, cell: Vector2i) -> int:
	var item: String = Data.action(id).get("shows", "")
	return _available(ch, cell, item) if not item.is_empty() else -1


func _raw_food(ch: Character, cell: Vector2i) -> String:
	for id: String in Data.items:
		if Data.item(id).get("raw", false) and _available(ch, cell, id) > 0:
			return id
	return ""


## An injury during work. A small cut is only a message; a bad one returns its text for the
## question whether to go on.
func _injure(ch: Character, type: String) -> String:
	var c := ch.body.add_condition(type)
	if type in Body.FRACTURES:
		return "You fell! Your %s is broken." % c.location
	if type == "deep_wound":
		return "A deep cut on your %s! You're bleeding." % c.location
	world.message.emit("You cut your %s." % c.location)
	return ""


func _risk(ch: Character, chance: float, condition: String, text: String) -> void:
	if _rng.randf() < chance:
		var had := not ch.body.find(condition).is_empty()
		ch.body.add_condition(condition)
		# A condition caught again announces itself ("... gets worse").
		if not had:
			world.message.emit(text)


func _drink(ch: Character, water: String, amount: float) -> void:
	_think_of_hot_drink(ch, water)
	match water:
		"ginger_tea":
			ch.body.restore({water = amount})
			var sick := ch.body.find("stomach")
			if not sick.is_empty():
				sick.severity = maxf(0.0, float(sick.severity) - GINGER_EASES)
				ch.body.conditions_changed.emit()
				world.message.emit("The ginger tea settles your stomach.")
		"sea":
			ch.body.restore({water = -amount * 0.4})
			world.message.emit("Salty! Seawater makes the thirst worse.")
		"stream":
			ch.body.restore({water = amount})
			_risk(ch, world.water_risk, "stomach", "Your stomach turns. The water wasn't safe.")
		_:
			ch.body.restore({water = amount})


func _eat(ch: Character, stack: Dictionary) -> void:
	var storage := _storage_with(ch, stack)
	if not ch.owns(stack) and storage == null:
		return
	var def := Data.item(stack.id)
	ch.body.eat(float(def.eat.food))
	# Food the island gave (not the crate's snacks).
	if stack.id not in ["snack", "drink_can"]:
		ch.note("ate_island")
	if def.get("raw", false):
		_risk(ch, float(def.get("raw_risk", RAW_FOOD_RISK)), "stomach", "Raw food... your stomach doesn't like it.")
	_use_one(ch, stack, storage)


func _drink_item(ch: Character, stack: Dictionary) -> void:
	var storage := _storage_with(ch, stack)
	if not ch.owns(stack) and storage == null:
		return
	var def := Data.item(stack.id)
	if def.has("drink"):
		ch.body.restore({water = def.drink.get("water", 0.0)})
		ch.body.eat(float(def.drink.get("food", 0.0)))
		_use_one(ch, stack, storage)
		if def.has("becomes"):
			# The empty can goes back where the full one was.
			var empty := Data.stack(def.becomes)
			if storage:
				world.drop(ch.cell, storage.add(empty))
			else:
				_give(ch, empty)
		return
	_drink(ch, stack.data.water, float(def.capacity))
	if storage and not ch.owns(stack):
		_empty_one_kept(storage, stack)
	else:
		_empty_one(ch, stack)


## The storage within reach (this hex or one next to it) that holds this very stack, or null.
func _storage_with(ch: Character, stack: Dictionary) -> Storage:
	for c in [ch.cell] + world.neighbors(ch.cell):
		if not world.is_near(ch.cell, c):
			continue
		var obj := world.object_at(c)
		var pile := world.pile_at(c)
		for storage: Storage in [obj.storage if obj else null, pile.storage if pile else null]:
			if storage and storage.stacks.any(func(s: Dictionary) -> bool: return is_same(s, stack)):
				return storage
	return null


## Uses up one of a stack, carried or kept in storage.
func _use_one(ch: Character, stack: Dictionary, storage: Storage) -> void:
	if ch.owns(stack) or storage == null:
		ch.use_one(stack)
		return
	stack.count -= 1
	storage.prune()


## A container kept in storage is drunk from: it stays there, empty.
func _empty_one_kept(storage: Storage, stack: Dictionary) -> void:
	if int(stack.count) > 1:
		stack.count -= 1
		var empty := Data.stack(stack.id, 1, stack.data)
		empty.data.erase("water")
		storage.add(empty)
	else:
		stack.data.erase("water")
	storage.changed.emit()


## What can go on the fire with water to boil: metal always; a plastic bottle or a coconut
## shell once the character knows how (docs/design/water.md).
## What ginger tea can be brewed in: a container that can go on the fire, with fresh water (not
## seawater, not already tea).
func _brewable(ch: Character) -> Callable:
	var others := ch.knowledge.knows("fire_containers")
	return func(s: Dictionary) -> bool:
		var def := Data.item(s.id)
		var fits: bool = def.get("metal", false) or (others and def.has("fire_risk"))
		return fits and s.data.get("water", "") in ["stream", "rain", "boiled"]


func _boilable(ch: Character) -> Callable:
	var others := ch.knowledge.knows("fire_containers")
	return func(s: Dictionary) -> bool:
		var def := Data.item(s.id)
		var fits: bool = def.get("metal", false) or (others and def.has("fire_risk"))
		return fits and s.data.get("water", "") in BOILS


## Water that boiling changes: spring and rainwater (safe), sea water (salt).
const BOILS := ["stream", "sea", "rain"]


## Water the hot stones boil: anything fresh that isn't boiled yet.
static func _untreated(s: Dictionary) -> bool:
	return is_container(s) and s.data.get("water", "") in ["stream", "rain"]


## Every container with water that can go on the fire goes on together. A bottle can melt,
## a shell can crack: then the water is lost with it.
func _boil(ch: Character) -> void:
	var boilable := _boilable(ch)
	var salty := false
	var lost: Array[String] = []
	var boiled := 0
	for entry: Dictionary in ch.inventory.entries():
		var s: Dictionary = entry.stack
		if not boilable.call(s):
			continue
		var risk := float(Data.item(s.id).get("fire_risk", 0.0))
		if risk > 0.0 and _rng.randf() < risk:
			lost.append(Data.item(s.id).name.to_lower())
			ch.use_one(s)
			continue
		if s.data.water == "sea":
			salty = true
		else:
			s.data.water = "boiled"
			boiled += 1
			if Data.item(s.id).get("metal", false):
				ch.practice["boiling"] = int(ch.practice.get("boiling", 0)) + 1
			if risk > 0.0:
				ch.knowledge.advance("fire_containers", Knowledge.State.MADE)
	ch.inventory.changed.emit()
	ch.knowledge.check(ch, world)
	if not lost.is_empty():
		world.message.emit("The %s gave way in the heat. The water is lost." % lost[0])
	elif salty:
		world.message.emit("Boiling doesn't take the salt out.")
	elif boiled > 0:
		world.message.emit("Boiled water: safe to drink.")


## The technology behind an action has been done at least once.
func _made(ch: Character, action_id: String) -> void:
	var id := Data.discovery_of_action(action_id)
	if not id.is_empty():
		ch.knowledge.advance(id, Knowledge.State.MADE)


# --- Making things (the Make tab) ---------------------------------------------

## Recipes the character knows, in data order.
func recipes(ch: Character) -> Array[String]:
	var result: Array[String] = []
	for id: String in Data.recipes:
		if ch.knowledge.knows(Data.recipe(id).discovery):
			result.append(id)
	return result


## What a recipe needs and whether it's there: [{label, icon, ok}] for materials and tools.
func recipe_needs(ch: Character, id: String) -> Array:
	var make := Data.recipe(id)
	var result := []
	for item: String in make.get("uses", {}):
		var need := int(make.uses[item])
		var have := _available(ch, ch.cell, item)
		result.append({label = "%s %d/%d" % [Data.item(item).name.to_lower(), mini(have, need), need], icon = Data.item(item).icon, ok = have >= need})
	if make.get("lashing", false):
		result.append({label = "rope, or %d cloth strips" % LASHING_STRIPS, icon = "cable", ok = _has_lashing(ch)})
	for tool: String in make.get("tools", []):
		match tool:
			"blade":
				result.append({label = "a sharp edge to work it", icon = "sharp_stone", ok = _has_blade(ch)})
			"hammerstone":
				var stones := _available(ch, ch.cell, "stones")
				result.append({label = "another stone to strike with", icon = "stones", ok = stones >= int(make.get("uses", {}).get("stones", 0)) + 1})
			"sheet":
				result.append({label = "the aluminium sheet", icon = "sheet", ok = _available(ch, ch.cell, "aluminium_sheet") > 0})
	return result


## A task that makes a recipe, or {} with nothing to do.
func make_recipe_task(ch: Character, id: String) -> Dictionary:
	var task := make_task(Data.recipe(id).action, ch.cell)
	task.special = "make"
	task.recipe = id
	return task


func _make(ch: Character, id: String) -> void:
	var make := Data.recipe(id)
	for need: Dictionary in recipe_needs(ch, id):
		if not need.ok:
			world.message.emit("Couldn't make it: something is missing.")
			return
	for item: String in make.get("uses", {}):
		_consume(ch, ch.cell, item, int(make.uses[item]))
	if make.get("lashing", false):
		_use_lashing(ch)
	for item: String in make.gives:
		_give_made(ch, Data.stack(item, int(make.gives[item])))
	ch.knowledge.advance(make.discovery, Knowledge.State.MADE)
	world.message.emit("%s made." % make.name)


## Something just made: a bag or footwear goes on if that place is free, the rest into the hands.
func _give_made(ch: Character, item: Dictionary) -> void:
	var slot: String = Data.item(item.id).get("wear", "")
	if slot in ["shoulder", "feet"] and ch.inventory.worn.get(slot) == null:
		world.drop_all(ch.cell, ch.inventory.wear(item))
		return
	_give(ch, item)


## New footwear goes straight on if the feet are bare, else into the hands.
func _put_on_feet(ch: Character, item: Dictionary) -> void:
	var name: String = Data.item(item.id).name.to_lower()
	if ch.inventory.worn.get("feet") == null:
		ch.inventory.wear(item)
		world.message.emit("You put on the %s." % name)
	else:
		_give(ch, item)
		world.message.emit("%s made." % Data.item(item.id).name)


## Each step wears footwear out; a bare foot can be cut. Wading soaks legs and feet.
func on_step(ch: Character, cell: Vector2i) -> void:
	world.update_sight()
	if world.is_covered_reef(cell):
		_swim_step(ch)
	elif world.terrain_at(cell) == "reef":
		_reef_step(ch)
	var feet = ch.inventory.worn.get("feet")
	var terrain := world.terrain_at(cell)
	if terrain == "shallow":
		var soaked := false
		for slot: String in ["legs", "feet"]:
			var s = ch.inventory.worn.get(slot)
			if s != null and Data.item(s.id).get("wets", slot == "feet") and Data.wetness(s) < 2:
				Data.set_wetness(s, 2)
				soaked = true
		if soaked:
			world.message.emit("You wade in. The water soaks you to the knees.")
			ch.inventory.changed.emit()
	var obj := world.object_at(cell)
	var rocky := terrain == "stone" or (obj != null and obj.type == "rock")
	if feet == null:
		var chance: float = BAREFOOT_CUT.get(terrain, BAREFOOT_CUT_ELSEWHERE) * (2.0 if rocky and terrain != "stone" else 1.0) * STEP_SHARE
		if _rng.randf() < chance:
			ch.body.add_condition("wound", ["left leg", "right leg"][_rng.randi() % 2])
			world.message.emit("Ouch! You stepped on something sharp.")
		return
	var lasts := float(Data.item(feet.id).get("lasts_steps", 0.0))
	if lasts <= 0.0:
		return
	var wear := (ROCKY_WEAR if rocky else 1.0) * (WET_WEAR if Data.wetness(feet) > 0 else 1.0) * STEP_SHARE
	feet.data.used = float(feet.data.get("used", 0.0)) + wear
	if feet.data.used >= lasts:
		ch.inventory.worn.erase("feet")
		world.message.emit("Your %s fell apart. You're barefoot now." % Data.item(feet.id).name.to_lower())
	ch.inventory.changed.emit()


## Drinking cold water while cold (or while it's cold out) brings the thought of something hot:
## half of the idea of ginger tea.
func _think_of_hot_drink(ch: Character, water: String) -> void:
	if water == "ginger_tea" or ch.practice.has("wanted_hot_drink"):
		return
	var cold := float(ch.body.needs.temperature) < Body.COLD_WARNING + 10.0 \
		or (not GameClock.is_daylight() and Weather.raining)
	if cold:
		ch.practice["wanted_hot_drink"] = 1
		world.message.emit("Brr. Something hot to drink would be good now.")
		ch.knowledge.check(ch, world)


## Swimming over the covered reef soaks everything: clothes, and all that is carried.
func _swim_step(ch: Character) -> void:
	var soaked := false
	var stacks: Array = ch.worn_stacks()
	for e: Dictionary in ch.inventory.entries():
		stacks.append(e.stack)
	for s: Dictionary in stacks:
		if Data.item(s.id).get("wets", false) and Data.wetness(s) < 2:
			Data.set_wetness(s, 2)
			soaked = true
	if soaked:
		world.message.emit("You swim. The sea soaks you and everything you carry.")
		ch.inventory.changed.emit()


## A step on the reef: a hidden stonefish, or sharp coral.
func _reef_step(ch: Character) -> void:
	var shod: float = FOOTWEAR_ON_REEF if ch.inventory.worn.get("feet") != null else 1.0
	var foot: String = ["left leg", "right leg"][_rng.randi() % 2]
	if _rng.randf() < STONEFISH_CHANCE * shod:
		ch.body.add_condition("poisoned", foot)
		world.message.emit("A stab of pain in your foot! A stonefish, hidden like a stone.")
		ch.knowledge.notice(["danger:stonefish"])
	elif _rng.randf() < CORAL_CUT_CHANCE * shod:
		ch.body.add_condition("wound", foot)
		world.message.emit("Sharp coral cuts your foot.")
		ch.knowledge.notice(["danger:coral"])


## The map from the bottle: an X near the hill. Reading it marks the spot.
func _read_map(ch: Character, stack: Dictionary) -> void:
	var at = stack.data.get("x", [])
	if at is Array and at.size() == 2:
		at = Vector2i(at[0], at[1])
	if not (at is Vector2i):
		return
	var cell: Vector2i = at
	if world.object_at(cell) == null:
		world.add_object("x_mark", cell)
	world.mark_seen(cell)
	world.message.emit("A hand-drawn map of this very island! An X near the small hill, inland.")


## The papyrus from the statue: a hand-drawn sheet in a scientist's hurried style, the recipe
## for a coconut telephone. Reading it teaches the recipe.
func _read_papyrus(ch: Character) -> void:
	world.observed.emit("The papyrus", PAPYRUS_TEXT)
	ch.knowledge.advance("coconut_telephone", Knowledge.State.THEORY)


## A stone or a sharp edge to crack a coconut open.
func _has_edge(ch: Character) -> bool:
	return _available(ch, ch.cell, "stones") > 0 or _has_blade(ch)


## Something that cuts: a sharp stone, an aluminium shard.
func _has_blade(ch: Character) -> bool:
	return _has(ch, ch.cell, func(s: Dictionary) -> bool: return Data.item(s.id).get("blade", false))


## Rope to lash with (the crash cable, a seat belt), or cloth strips.
func _has_lashing(ch: Character) -> bool:
	return _has(ch, ch.cell, is_rope) or _available(ch, ch.cell, "cloth_strips") >= LASHING_STRIPS


## Uses cloth strips if there are enough (rope is worth keeping), else a piece of rope.
func _use_lashing(ch: Character) -> bool:
	if _consume(ch, ch.cell, "cloth_strips", LASHING_STRIPS):
		return true
	for id: String in Data.items:
		if Data.item(id).get("rope", false) and _consume(ch, ch.cell, id, 1):
			return true
	return false


## Cracked on a stone: the water is drunk right away, the meat, shell halves and husk are kept.
func _open_coconut(ch: Character, stack: Dictionary) -> void:
	if not ch.owns(stack) or not _has_edge(ch):
		return
	var def := Data.item(stack.id)
	ch.use_one(stack)
	_made(ch, "open_coconut")
	ch.body.restore({water = float(def.get("open_water", 0.0))})
	for id: String in def.opens_to:
		_give(ch, Data.stack(id, int(def.opens_to[id])))
	world.message.emit("Cracked open. You drink the sweet coconut water.")


## Sweeping a cloth through the shallows: a few small fish, and a soaked cloth.
func _scoop(ch: Character, cell: Vector2i) -> void:
	_equip(ch, cell, is_cloth)
	var entry := ch.inventory.find(is_cloth)
	if entry.is_empty():
		return
	var cloth: Dictionary = entry.stack
	if int(cloth.count) > 1:
		cloth.count -= 1
		ch.inventory.normalize()
		var wet := Data.stack(cloth.id, 1, cloth.data)
		Data.set_wetness(wet, 2)
		_give(ch, wet)
	else:
		Data.set_wetness(cloth, 2)
	var n := world.take_resource(cell, "small_fish", _rng.randi_range(SCOOP_MIN, SCOOP_MAX))
	_made(ch, "scoop_fish")
	if n > 0:
		_give(ch, Data.stack("raw_small_fish", n))
		world.message.emit("A small fish flaps in the wet cloth." if n == 1 else "%d small fish flap in the wet cloth." % n)
	else:
		world.message.emit("Only water runs out of the cloth.")
	ch.inventory.changed.emit()


func _spear_fish(ch: Character, cell: Vector2i) -> void:
	var tries := int(ch.practice.get("fishing", 0))
	var chance := minf(FISH_MAX_CHANCE, FISH_BASE_CHANCE + FISH_PRACTICE_BONUS * tries)
	var spear := _usable_tool(ch, cell, "spear")
	if not spear.is_empty():
		chance += float(Data.item(spear.id).get("catch_bonus", 0.0))
		if float(spear.data.get("sharp", 100.0)) < Data.DULL_BELOW:
			chance *= BLUNT_SPEAR
	if _rng.randf() < chance and world.take_resource(cell, "fish", 1) > 0:
		_give(ch, Data.stack("raw_fish"))
		world.message.emit("Got one! A fish wriggles on the spear.")
		ch.practice["fishing_hits"] = int(ch.practice.get("fishing_hits", 0)) + 1
		ch.knowledge.check(ch, world)
	else:
		ch.practice["fishing"] = tries + 1
		world.message.emit("The fish were quicker this time. It gets easier with practice.")
		ch.knowledge.check(ch, world)


func _clean_wound(ch: Character) -> void:
	var entry := ch.inventory.find(has_water)
	if entry.is_empty():
		return
	var water: String = entry.stack.data.water
	_empty_one(ch, entry.stack)
	var unwrapped := false
	for c in ch.body.wounds("cleaned"):
		c.cleaned = true
		# A bandaged wound is washed with the bandage off: it needs a new one.
		if c.bandaged:
			c.bandaged = false
			unwrapped = true
	ch.inventory.changed.emit()
	ch.body.conditions_changed.emit()
	var text := "Seawater stings, but the wound is clean." if water == "sea" else "The wound is clean."
	world.message.emit(text + (" Bandage it again." if unwrapped else ""))


## Empties one container of a stack: the others keep their water.
func _empty_one(ch: Character, stack: Dictionary) -> void:
	if int(stack.count) > 1:
		stack.count -= 1
		ch.inventory.normalize() # an armful of one goes back to one hand
		var empty := Data.stack(stack.id, 1, stack.data)
		empty.data.erase("water")
		_give(ch, empty)
	else:
		stack.data.erase("water")
	ch.inventory.changed.emit()


func _bandage(ch: Character, cell: Vector2i) -> void:
	var open := ch.body.wounds("bandaged")
	if open.is_empty():
		return
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.type == "deep_wound" and b.type != "deep_wound")
	if not _use_dressing(ch, cell):
		return
	open[0].bandaged = true
	ch.body.conditions_changed.emit()
	world.message.emit("Bandaged.")


## A branch tied along the broken bone with cloth.
func _splint(ch: Character, cell: Vector2i) -> void:
	var broken := ch.body.unsplinted()
	if broken.is_empty() or _available(ch, cell, "branches") < 1 or not _use_dressing(ch, cell):
		return
	_consume(ch, cell, "branches", 1)
	broken[0].bandaged = true
	ch.body.conditions_changed.emit()
	world.message.emit("Splinted.")


func _has_dressing(ch: Character, cell: Vector2i) -> bool:
	return _available(ch, cell, "cloth_strips") > 0 or _available(ch, cell, "first_aid_kit") > 0


## Uses a bandage from the first-aid kit, or a cloth strip; false if there is neither.
func _use_dressing(ch: Character, cell: Vector2i) -> bool:
	if _available(ch, cell, "first_aid_kit") > 0:
		_equip(ch, cell, func(s: Dictionary) -> bool: return s.id == "first_aid_kit")
		var kit := ch.inventory.find(func(s: Dictionary) -> bool: return s.id == "first_aid_kit")
		if not kit.is_empty():
			kit.stack.data.uses = int(kit.stack.data.get("uses", 1)) - 1
			if kit.stack.data.uses <= 0:
				ch.inventory.remove_at(kit.row, kit.index)
			ch.inventory.changed.emit()
		return true
	return _consume(ch, cell, "cloth_strips", 1)


func _light_fire(ch: Character, cell: Vector2i) -> void:
	var chance := minf(FIRE_MAX_CHANCE, FIRE_BASE_CHANCE + FIRE_PRACTICE_BONUS * ch.fire_practice)
	var fire := world.object_at(cell)
	var embers := false
	if fire and fire.data.get("burned", false):
		chance += RELIGHT_BONUS
		embers = GameClock.minutes - float(fire.data.get("out_at", -1e9)) < EMBERS_MINUTES
		if embers:
			chance += EMBERS_BONUS
		chance = minf(RELIGHT_MAX_CHANCE, chance)
	if ch.body.needs.rest < 30.0:
		chance *= 0.5
	if Weather.raining:
		chance *= 0.3
	if _rng.randf() < chance:
		_start_fire(ch, cell)
		if embers:
			world.message.emit("The warm embers catch at once. Feed the fire before it goes out.")
		else:
			world.message.emit("Fire! Feed it before it goes out.")
	else:
		ch.fire_practice += 1
		world.message.emit("Only smoke this time. It gets easier with practice.")


## The raised hut (docs/design/shelter.md#raised-hut): logs (4 posts and a ridge), branches (the
## floor), ropes; leaves for the roof (12) and the walls (8; pandanus leaves do for walls), or
## the metal sheet as roof and 4 leaves on it. A lean-to raised into a hut already has a log,
## its branches and its roof: the walls and 4 more leaves on the roof.
const HUT_LOGS := 5
const HUT_BRANCHES := 10
const HUT_ROPES := 4
const HUT_LEAVES := 20
const HUT_LEAVES_WITH_SHEET := 12
const HUT_UPGRADE_LEAVES := 12


## Palm leaves, and pandanus leaves for the walls: how many are at hand of both.
func _hut_leaves_at_hand(ch: Character, cell: Vector2i) -> int:
	return _available(ch, cell, "leaves") + mini(8, _available(ch, cell, "pandanus_leaves"))


func _hut_roof(ch: Character, cell: Vector2i) -> String:
	return "leaves" if _hut_leaves_at_hand(ch, cell) >= HUT_LEAVES else "aluminium_sheet"


## Leaves for the roof and the walls (or the sheet as roof, with fewer leaves).
func _hut_leaves(r: Array, ch: Character, cell: Vector2i, leaves: int, with_sheet: int) -> void:
	var have := _hut_leaves_at_hand(ch, cell)
	var ok := have >= leaves or (have >= with_sheet and _available(ch, cell, "aluminium_sheet") >= 1)
	if leaves == with_sheet:
		_resource(r, have >= leaves, "Leaves %d/%d" % [mini(have, leaves), leaves], "needs %d leaves" % leaves)
	else:
		_resource(r, ok, "Leaves %d/%d, or %d and a metal sheet" % [mini(have, leaves), leaves, with_sheet],
			"needs %d leaves, or %d and a metal sheet" % [leaves, with_sheet])


## Takes the wall leaves from pandanus leaves first (up to 8), the rest palm leaves.
func _consume_hut_leaves(ch: Character, cell: Vector2i, n: int) -> void:
	var pandanus := mini(mini(8, n), _available(ch, cell, "pandanus_leaves"))
	if pandanus > 0:
		_consume(ch, cell, "pandanus_leaves", pandanus)
	_consume(ch, cell, "leaves", n - pandanus)


## The raft (docs/design/endings.md): branches for its roof frame; high tide to clear the reef;
## what a wreck on the reef costs; the chance of rescue with no water at all.
const RAFT_ROOF_BRANCHES := 4
const RAFT_HIGH_TIDE := 0.6
const RAFT_WRECK_LOGS := 3
const RAFT_WRECK_ROPES := 2
const RAFT_NO_WATER_LUCK := 0.01
const ROPES := ["rope", "cable", "seat_belt"]


func _ropes_at_hand(ch: Character, cell: Vector2i) -> int:
	var n := 0
	for id: String in ROPES:
		n += _available(ch, cell, id)
	return n


## Takes up to n ropes (any kind) from what is at hand; how many it took.
func _consume_ropes(ch: Character, cell: Vector2i, n: int) -> int:
	var taken := 0
	for id: String in ROPES:
		var k := mini(n - taken, _available(ch, cell, id))
		if k > 0 and _consume(ch, cell, id, k):
			taken += k
	return taken


## Lashes what is at hand into the deck: logs and ropes, up to what it needs.
func _raft_deck(ch: Character, cell: Vector2i) -> void:
	var raft := world.object_at(cell)
	if raft == null or raft.type != "raft":
		return
	var logs := mini(World.RAFT_LOGS - int(raft.data.logs), _available(ch, cell, "logs"))
	if logs > 0 and _consume(ch, cell, "logs", logs):
		raft.data.logs = int(raft.data.logs) + logs
	raft.data.ropes = int(raft.data.ropes) + _consume_ropes(ch, cell, maxi(0, World.RAFT_ROPES - int(raft.data.ropes)))
	world.update_raft_look(raft)
	if world.raft_part(raft, "deck"):
		world.message.emit("The deck is done: %d logs lashed tight. It floats." % World.RAFT_LOGS)
	else:
		world.message.emit("The deck: %d of %d logs, %d of %d ropes." % [mini(int(raft.data.logs), World.RAFT_LOGS), World.RAFT_LOGS, mini(int(raft.data.ropes), World.RAFT_ROPES), World.RAFT_ROPES])


## Pushing off: at high tide with the wind off the shore the raft clears the reef and the voyage
## decides the ending; otherwise the surf throws it onto the reef.
func _set_sail(ch: Character, cell: Vector2i) -> void:
	var raft := world.object_at(cell)
	if raft == null or raft.type != "raft":
		return
	ch.note("set_sail")
	if world.tide_level() < RAFT_HIGH_TIDE or not Weather.offshore:
		raft.data.logs = maxi(0, int(raft.data.logs) - RAFT_WRECK_LOGS)
		raft.data.ropes = maxi(0, int(raft.data.ropes) - RAFT_WRECK_ROPES)
		world.update_raft_look(raft)
		ch.body.add_condition("wound")
		var why := "the wind drove it back" if not Weather.offshore else "the tide was too low to clear the reef"
		world.observed.emit("Wrecked on the reef", "The surf caught the raft and threw it onto the reef: %s. Logs and rope tore loose, and you washed ashore bruised. The raft can be mended." % why)
		return
	var days := world.raft_supplies(raft)
	var ending := "raft_barely"
	if days.water < 1.0:
		ending = "raft_lucky" if _rng.randf() < RAFT_NO_WATER_LUCK else "raft_lost"
	elif days.water >= World.RAFT_WATER_DAYS and days.food >= World.RAFT_FOOD_DAYS:
		ending = "raft_well"
	world.sailed.emit(ending)


## Lays what is at hand into the sign: stones first, then logs, until it is done.
func _make_bolder(ch: Character, cell: Vector2i) -> void:
	var sign := world.object_at(cell)
	if sign == null or sign.type != "sand_drawing":
		return
	if sign.data.shape in ["sos", "help"]:
		ch.note("bolder_words")
	var need := World.SIGN_FULL - world.sign_fill(sign)
	var stones := mini(need, _available(ch, cell, "stones"))
	if stones > 0 and _consume(ch, cell, "stones", stones):
		sign.data.stones = int(sign.data.get("stones", 0)) + stones
		need -= stones
	while need > 0 and _consume(ch, cell, "logs", 1):
		sign.data.logs = int(sign.data.get("logs", 0)) + 1
		need -= World.LOG_AS_STONES
	world.update_sign_look(sign)
	if world.is_sign_bold(sign):
		world.message.emit("The sign is done: big and bold, laid out to last.")
	else:
		world.message.emit("The sign is about %d%% laid out. More stones or logs will finish it." % roundi(100.0 * world.sign_fill(sign) / World.SIGN_FULL))


func _start_fire(ch: Character, cell: Vector2i) -> void:
	_made(ch, "light_fire")
	ch.note("lit_fire")
	_consume(ch, cell, "tinder", 1, is_dry)
	_consume(ch, cell, "branches", 1, is_dry)
	world.light_fire(world.object_at(cell), FIRST_FIRE_MINUTES)


## The hidden way to make fire: farsighted glasses focus the sun. Never hinted.
func _sun_fire_possible(ch: Character) -> bool:
	var hour := GameClock.hour()
	if Weather.raining or hour < 9.0 or hour > 16.0:
		return false
	var fireplace := _unlit_fireplace_near(ch.cell)
	return fireplace != null and _available(ch, ch.cell, "tinder", is_dry) > 0 \
		and _available(ch, ch.cell, "branches", is_dry) > 0


func _focus_sunlight(ch: Character) -> void:
	var fireplace := _unlit_fireplace_near(ch.cell)
	if fireplace == null or not _sun_fire_possible(ch):
		return
	if _rng.randf() < SUN_FIRE_CHANCE:
		_start_fire(ch, world.position_to_cell(fireplace.position))
		world.message.emit("The sun through your glasses lit the tinder!")
	else:
		world.message.emit("A wisp of smoke, then nothing. The sun moved behind a cloud.")


func _unlit_fireplace_near(cell: Vector2i) -> MapObject:
	for c in [cell] + world.neighbors(cell):
		var obj := world.object_at(c)
		if obj and obj.type == "fireplace" and obj.fuel <= 0.0:
			return obj
	return null


## Takes whatever fits from the pile on a hex into the hands, pockets and bag.
func _pick_up(ch: Character, cell: Vector2i) -> void:
	var pile := world.pile_at(cell)
	if pile == null:
		return
	var taken: Array[String] = []
	_pick_up_from(ch, pile, taken)
	# Busy hands: what they hold goes into pockets and the bag where it fits, then try again.
	if not pile.storage.is_empty() and _stash_hands(ch):
		_pick_up_from(ch, pile, taken)
	if taken.is_empty():
		world.message.emit("No room: your hands, pockets and bag are full.")
	elif not pile.storage.is_empty():
		world.message.emit("Picked up the %s. The rest doesn't fit." % " and the ".join(taken))


## Puts everything carried (hands, pockets, bag; not what is worn or dragged) into a storage, as
## much as fits. How many stacks went in.
func put_all(ch: Character, storage: Storage) -> int:
	var moved := 0
	var full := false
	for row: String in ["hands", "pockets", "bag"]:
		var list: Array = ch.inventory.slots[row]
		for i in list.size():
			var s = list[i]
			if not (s is Dictionary):
				continue
			ch.inventory.remove_at(row, i)
			var left := storage.add(s)
			if left.count < s.count:
				moved += 1
			if left.count > 0:
				full = true
				if not ch.inventory.put_at(left, row, i):
					world.drop(ch.cell, left)
	ch.inventory.changed.emit()
	if full:
		world.message.emit("It's full: the rest stays with you.")
	return moved


## Takes everything from a storage that fits (busy hands put what they hold into pockets and the
## bag first). How many stacks came out, at least partly.
func take_all(ch: Character, storage: Storage) -> int:
	var taken: Array[String] = []
	_take_from(ch, storage, taken)
	if not storage.is_empty() and _stash_hands(ch):
		_take_from(ch, storage, taken)
	if taken.is_empty():
		world.message.emit("No room: your hands, pockets and bag are full.")
	elif not storage.is_empty():
		world.message.emit("Took the %s. The rest doesn't fit." % " and the ".join(taken))
	return taken.size()


func _take_from(ch: Character, storage: Storage, taken: Array[String]) -> void:
	for s in storage.stacks.duplicate():
		var left := ch.inventory.add(s)
		var name: String = Data.item(s.id).name.to_lower()
		if left.count < s.count and name not in taken:
			taken.append(name)
		s.count = left.count
	storage.prune()
	storage.changed.emit()


func _pick_up_from(ch: Character, pile: MapObject, taken: Array[String]) -> void:
	for s in pile.storage.stacks.duplicate():
		var left := ch.inventory.add(s)
		var name: String = Data.item(s.id).name.to_lower()
		if left.count < s.count and name not in taken:
			taken.append(name)
		s.count = left.count
	pile.storage.prune()


## Moves what the hands hold into pockets and the bag, as much as fits. Whether anything moved.
func _stash_hands(ch: Character) -> bool:
	var moved := false
	var hands: Array = ch.inventory.slots.hands
	for i in 2:
		var s = hands[i]
		if not (s is Dictionary):
			continue
		ch.inventory.remove_at("hands", i)
		var left := ch.inventory.stash(s)
		moved = moved or left.count < s.count
		if left.count > 0 and not ch.inventory.put_at(left, "hands", i):
			world.drop(ch.cell, left)
	ch.inventory.changed.emit()
	return moved


## The suitcase (wheels broken) is dragged with everything inside it.
func _drag_object(ch: Character, cell: Vector2i) -> void:
	var obj := world.object_at(cell)
	if obj == null or obj.storage == null or ch.inventory.is_dragging():
		return
	var item := Data.stack(obj.type, 1, {contents = obj.storage.stacks.duplicate(true)})
	ch.inventory.add(item)
	world.remove_object(cell)


## Puts something down on the character's hex; storage things (the suitcase) stand as objects.
func _put_down(ch: Character, s: Dictionary) -> void:
	if Data.item(s.id).has("storage") and world.object_at(ch.cell) == null:
		var obj := world.add_object(s.id, ch.cell)
		for item: Dictionary in s.data.get("contents", []):
			world.drop(ch.cell, obj.storage.add(item))
	else:
		world.drop(ch.cell, s)


func _release(ch: Character, sel: Dictionary) -> void:
	var s: Dictionary = sel.stack
	if Data.item(s.id).has("storage"):
		if world.object_at(ch.cell) != null:
			world.message.emit("No room for it here.")
			return
		ch.inventory.remove_at(sel.row, sel.index)
		var obj := world.add_object(s.id, ch.cell)
		for item: Dictionary in s.data.get("contents", []):
			world.drop(ch.cell, obj.storage.add(item))
		return
	world.drop(ch.cell, ch.inventory.remove_at(sel.row, sel.index))
