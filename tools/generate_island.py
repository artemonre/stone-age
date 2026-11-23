"""Generates the Castaway island map: data/maps/island.json.

Run from the project folder:  python tools/generate_island.py
The same seed always gives the same island. The layout follows the sketch in
docs/design/island.md (coordinates below are in that sketch's units):
- a rounded triangle: the north coast the longest side, tilted (lower in the west), the south
  coast short; the crash beach in the south-west corner, the wreck in the sea off it;
- the mountain in the north-east: cliffs all round (into the sea, into the lagoon), a rain-fed
  rock pool on its plateau, one slope up behind a wall of trees: a long way round with no trees
  from the north shore, or a short way straight through the forest, 2 trees to chop;
- a small hill with a cave between the west shore and the mountain;
- the lagoon on the east side, closed off by a reef that leads to a tiny islet;
- sandy beaches from the start along the south and up the east side; rocky shores on the west
  and the north, with a cove of tide pools on the west.
The places that later steps use (the cave, the summit, the driftwood beach...) are listed in
the map's "places".
"""
import json
import math
import random
from collections import deque

SEED = 11
COLS = 36
ROWS = 60
OUT = "data/maps/island.json"
# Trees to chop on the short way up the mountain.
SHORT_WAY_TREES = 2
# How many trees thick the wall round the way up is.
WALL_DEPTH = 3

LETTERS = {"grass": "g", "grass_dark": "h", "sand": "s", "water": "w", "fresh_water": "f", "dirt": "d",
           "stone": "r", "cliff": "c", "shallow": "l", "scrub": "b", "lagoon": "o", "reef": "e", "pools": "p"}

rng = random.Random(SEED)


# --- Hex geometry: flat-top hexes, columns stacked, odd columns shifted down (Godot's layout).

def neighbors(c, r):
    if c % 2 == 0:
        cells = [(c, r - 1), (c, r + 1), (c - 1, r - 1), (c - 1, r), (c + 1, r - 1), (c + 1, r)]
    else:
        cells = [(c, r - 1), (c, r + 1), (c - 1, r), (c - 1, r + 1), (c + 1, r), (c + 1, r + 1)]
    return [(x, y) for x, y in cells if 0 <= x < COLS and 0 <= y < ROWS]


def to_cube(c, r):
    z = r - (c - (c & 1)) // 2
    return c, -c - z, z


def distance(a, b):
    ax, ay, az = to_cube(*a)
    bx, by, bz = to_cube(*b)
    return max(abs(ax - bx), abs(ay - by), abs(az - bz))


def pixel(c, r):
    return c * 24, r * 16 + (c % 2) * 8


# --- The sketch: its units are mapped onto the map with 3 hexes of sea all round.
SK_X0, SK_X1, SK_Y0, SK_Y1 = 86.0, 474.0, 62.0, 482.0
PX_X0, PX_X1, PX_Y0, PX_Y1 = 3 * 24, (COLS - 3) * 24, 3 * 16, (ROWS - 3) * 16


def sketch(cell):
    x, y = pixel(*cell)
    return (SK_X0 + (x - PX_X0) / (PX_X1 - PX_X0) * (SK_X1 - SK_X0),
            SK_Y0 + (y - PX_Y0) / (PX_Y1 - PX_Y0) * (SK_Y1 - SK_Y0))


def nearest(cells_, point):
    return min(cells_, key=lambda cell: math.dist(sketch(cell), point))


def inside(point, polygon):
    x, y = point
    hit = False
    j = len(polygon) - 1
    for i in range(len(polygon)):
        xi, yi = polygon[i]
        xj, yj = polygon[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def segment_distance(p, a, b):
    ax, ay = a
    bx, by = b
    px, py = p
    t = max(0.0, min(1.0, ((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)))
    return math.dist(p, (ax + t * (bx - ax), ay + t * (by - ay)))


# --- Smooth noise for the coastline, the forests and the scrub.

def make_noise(scale):
    grid = {}

    def value(ix, iy):
        if (ix, iy) not in grid:
            grid[(ix, iy)] = rng.random()
        return grid[(ix, iy)]

    def noise(x, y):
        fx, fy = x / scale, y / scale
        ix, iy = math.floor(fx), math.floor(fy)
        tx, ty = fx - ix, fy - iy
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        top = value(ix, iy) * (1 - tx) + value(ix + 1, iy) * tx
        bottom = value(ix, iy + 1) * (1 - tx) + value(ix + 1, iy + 1) * tx
        return top * (1 - ty) + bottom * ty

    return noise


coast_x = make_noise(30)
coast_y = make_noise(30)
forest = make_noise(60)
scrub = make_noise(45)
patches = make_noise(40)

ISLAND = [(118, 152), (250, 116), (392, 78), (420, 72), (434, 86), (430, 112), (396, 212), (352, 306),
          (300, 420), (290, 440), (270, 455), (252, 458), (176, 470), (150, 474), (136, 462), (132, 442),
          (92, 190), (90, 165), (100, 155)]
# The mountain reaches the coast on the north and east: its cliffs drop straight into the sea.
MOUNTAIN = [(326, 92), (398, 64), (460, 64), (460, 118), (398, 204), (346, 190), (322, 142)]
LAGOON = [(352, 306), (396, 212), (454, 224), (416, 336)]
# The reef rings the lagoon: from the mountain's foot out and round to the south beach, and a
# spur out to the islet.
REEF = [((402, 214), (454, 224)), ((454, 224), (416, 336)), ((416, 336), (350, 318)), ((432, 290), (452, 292))]
ISLET = (462, 292)
HILL = (212, 178)
HATCH = (180, 250)
RUM = (262, 448)
TREASURE = (250, 200)
COVE = (98, 300)
START = (142, 456)
WRECK = (76, 478)
ENGINE = (236, 300)

cells = [(c, r) for r in range(ROWS) for c in range(COLS)]
terrain = {}
heights = {}

# Land: the island's outline, a little wavy.
for cell in cells:
    sx, sy = sketch(cell)
    wobble = ((coast_x(sx, sy) - 0.5) * 14, (coast_y(sx + 300, sy) - 0.5) * 14)
    terrain[cell] = "grass" if inside((sx + wobble[0], sy + wobble[1]), ISLAND) else "water"
    if math.dist((sx, sy), ISLET) < 11:
        terrain[cell] = "sand"
for cell in cells:
    c, r = cell
    if c in (0, COLS - 1) or r in (0, ROWS - 1):
        terrain[cell] = "water"

# The lagoon and its reef.
for cell in cells:
    if terrain[cell] != "water":
        continue
    point = sketch(cell)
    if any(segment_distance(point, a, b) < 6.5 for a, b in REEF):
        terrain[cell] = "reef"
    elif inside(point, LAGOON):
        terrain[cell] = "lagoon"

# The mountain: cliffs all round, a plateau inside; then the slope, the summit and the pool.
mountain = {cell for cell in cells if terrain[cell] == "grass" and inside(sketch(cell), MOUNTAIN)}
for cell in mountain:
    heights[cell] = 2
    terrain[cell] = "cliff" if any(n not in mountain for n in neighbors(*cell)) else "stone"
plateau = [cell for cell in mountain if terrain[cell] == "stone"]
start_guess = nearest([cell for cell in cells if terrain[cell] == "grass"], START)
ring = [cell for cell in mountain if terrain[cell] == "cliff"
        and any(n in mountain and terrain[n] == "stone" for n in neighbors(*cell))
        and any(n not in mountain and terrain[n] == "grass" for n in neighbors(*cell))]
slope = min(ring, key=lambda cell: distance(cell, start_guess))
terrain[slope] = "grass"
heights[slope] = 1
summit = max(plateau, key=lambda cell: min(distance(cell, n) for n in ring))
pool = next(cell for cell in sorted(plateau, key=lambda cell: distance(cell, summit))
            if cell != summit and all(n in mountain for n in neighbors(*cell)))
terrain[pool] = "fresh_water"

# The small hill: a knot of cliffs that can't be climbed, the cave at its foot on the south side.
hill_centre = nearest([cell for cell in cells if terrain[cell] == "grass" and cell not in mountain], HILL)
hill = {hill_centre, *[n for n in neighbors(*hill_centre) if terrain[n] == "grass"][:4]}
for cell in hill:
    terrain[cell] = "cliff"
    heights[cell] = 2
cave = max((n for cell in hill for n in neighbors(*cell) if n not in hill and terrain[n] == "grass"),
           key=lambda cell: pixel(*cell)[1])


def coastal(cell):
    return any(terrain[n] in ("water", "lagoon", "reef") for n in neighbors(*cell))


def sandy(cell):
    """The south and the east (below the mountain) are sandy; the west and the north rocky."""
    sx, sy = sketch(cell)
    return sy > 410 or (sx > 280 and sy > 190) or any(terrain[n] == "lagoon" for n in neighbors(*cell))


# Coasts: beaches in the south and east (wider on the windward south-east), rocky shores in the
# west and north; a cove of tide pools on the west.
to_sea = {cell: 0 for cell in cells if terrain[cell] in ("water", "lagoon")}
queue = deque(to_sea)
while queue:
    cell = queue.popleft()
    for n in neighbors(*cell):
        if n not in to_sea:
            to_sea[n] = to_sea[cell] + 1
            queue.append(n)
driftwood = []
for cell in cells:
    if terrain[cell] != "grass" or cell in mountain or cell in hill:
        continue
    sx, sy = sketch(cell)
    if sandy(cell):
        windward = sx > 230 and sy > 330
        width = 3 if windward else 2
        if to_sea[cell] <= width:
            terrain[cell] = "sand"
            if windward and to_sea[cell] == 1:
                driftwood.append(cell)
    elif to_sea[cell] == 1:
        terrain[cell] = "stone"
cove = sorted((cell for cell in cells if terrain[cell] == "stone" and coastal(cell)),
              key=lambda cell: math.dist(sketch(cell), COVE))[:4]
for cell in cove:
    terrain[cell] = "pools"

# Inland: grass, belts of coastal scrub, patches of dry forest and bare earth; the forest all
# round the mountain.
for cell in cells:
    if terrain[cell] != "grass" or cell in mountain or cell == slope or cell == cave:
        continue
    sx, sy = sketch(cell)
    near_mountain = min(distance(cell, m) for m in mountain) <= 3
    if near_mountain:
        terrain[cell] = "grass_dark"
    elif forest(sx * 3, sy * 3) > 0.64:
        terrain[cell] = "grass_dark"
    elif scrub(sx * 3, sy * 3) > 0.6 and distance(cell, start_guess) > 3:
        terrain[cell] = "scrub"
    elif patches(sx * 3 + 500, sy * 3) > 0.78:
        terrain[cell] = "dirt"

# --- Objects.
objects = []
taken = set()


def place(kind, cell, **extra):
    taken.add(cell)
    objects.append({"type": kind, "cell": list(cell), **extra})


def in_front(cell):
    """Hexes drawn over this one (lower on screen): nothing tall may stand there."""
    c, r = cell
    return [n for n in neighbors(c, r) if pixel(*n)[1] > pixel(c, r)[1]]


# The crash site: the beach cell nearest the south-west corner.
beach = [cell for cell in cells if terrain[cell] == "sand" and math.dist(sketch(cell), ISLET) > 15]
crash = nearest(beach, START)
middle = nearest([cell for cell in cells if terrain[cell] != "water"], (260, 290))
around = sorted((n for n in neighbors(*crash) if terrain[n] in ("sand", "grass")), key=lambda cell: distance(cell, middle))
start, crate_cell = around[0], crash
suitcase_cell = next((cell for cell in around[1:] if terrain[cell] == "sand"), around[1])

reserved = {pool, slope, start, crate_cell, suitcase_cell, summit, cave, *neighbors(*cave), *neighbors(*pool),
            *in_front(suitcase_cell), *in_front(crate_cell), *in_front(start)}

# Two ways to the slope (docs/design/island.md). The long one: no trees, along the foot of the
# cliffs from the north coast. The short one: straight out from the slope through the forest, a
# tree on every other hex (2 or 3 to chop), trees on both sides.
def open_land(cell):
    return terrain[cell] not in ("water", "lagoon", "reef", "shallow", "fresh_water", "cliff")         and cell not in mountain and cell not in hill


def mountain_distance(cell):
    return min(distance(cell, m) for m in mountain)


foot = {cell for cell in cells if open_land(cell) and mountain_distance(cell) == 1}
slope_foot = min((n for n in neighbors(*slope) if n in foot), key=lambda cell: distance(cell, start_guess))
came_from = {slope_foot: None}
queue = deque([slope_foot])
while queue:
    cell = queue.popleft()
    for n in neighbors(*cell):
        if n in foot and n not in came_from:
            came_from[n] = cell
            queue.append(n)
north_end = min((cell for cell in came_from if coastal(cell)), key=lambda cell: sketch(cell)[1])
long_way = [north_end]
while came_from[long_way[-1]] is not None:
    long_way.append(came_from[long_way[-1]])
short_way = [slope_foot]
# The slope's foot, then tree, open, tree, open, tree, and on out through the wall's depth.
while len(short_way) < 2 * SHORT_WAY_TREES + 2 + WALL_DEPTH or mountain_distance(short_way[-1]) < 4:
    short_way.append(min((n for n in neighbors(*short_way[-1]) if open_land(n) and n not in short_way),
                         key=lambda cell: distance(cell, start_guess)))
short_trees = short_way[1:2 * SHORT_WAY_TREES:2]
ways = set(long_way) | set(short_way)

# The wall of trees before the way up, WALL_DEPTH trees thick: below the slope, both sides of the
# short way, and the outer side of the long way (it is entered only from the north shore); the
# ways themselves stay open but for the short way's trees.
LONG_WAY_ENTRANCE = 2
walled = set(short_way[1:2 * SHORT_WAY_TREES]) | set(long_way[LONG_WAY_ENTRANCE:]) | {slope}
wall = [cell for cell in cells if open_land(cell) and cell not in ways
        and min(distance(cell, w) for w in walled) <= WALL_DEPTH]
for cell in wall + short_trees:
    terrain[cell] = "grass_dark"
    place("tree", cell)
reserved |= ways

for cell in cells:
    if cell in reserved or cell in taken or distance(cell, crash) <= 2:
        continue
    t = terrain[cell]
    near_mountain = cell not in mountain and min(distance(cell, m) for m in mountain) <= 3
    if t == "grass_dark" and rng.random() < (0.8 if near_mountain else 0.5):
        place("tree", cell)
    elif t in ("grass", "dirt") and rng.random() < 0.05:
        place("tree", cell)
    elif t == "stone" and heights.get(cell, 0) == 2 and rng.random() < 0.12:
        place("tree", cell)
    elif t == "stone" and heights.get(cell, 0) == 0 and rng.random() < 0.2:
        place("rock", cell)

# Coconut palms line the sandy coast and the grass behind it; pandanus here and there.
def palm_spot(cell):
    if terrain[cell] == "sand":
        return any(terrain[n] in ("grass", "grass_dark", "dirt", "scrub") for n in neighbors(*cell)) or \
            math.dist(sketch(cell), ISLET) < 15
    if terrain[cell] in ("grass", "grass_dark", "dirt", "scrub") and heights.get(cell, 0) == 0:
        return any(terrain[n] == "sand" for n in neighbors(*cell))
    return False


palm_spots = [cell for cell in cells if palm_spot(cell) and cell not in reserved and cell not in taken
              and distance(cell, crash) >= 2]
for cell in palm_spots:
    roll = rng.random()
    if roll < 0.14:
        place("palm", cell)
    elif roll < 0.19:
        place("pandanus", cell)
near_palms = [cell for cell in palm_spots if cell not in taken and distance(cell, crash) <= 4]
for cell in rng.sample(near_palms, min(2, len(near_palms))):
    place("palm", cell)
for cell in cells:
    if terrain[cell] == "scrub" and cell not in taken and cell not in reserved and rng.random() < 0.04:
        place("pandanus", cell)

# Stones along the beaches, a couple close to the crash site for the first fireplace.
for cell in beach:
    if cell not in reserved and cell not in taken and distance(cell, crash) >= 2 and rng.random() < 0.05:
        place("rock", cell)
near_crash = [cell for cell in beach if cell not in reserved and cell not in taken and 3 <= distance(cell, crash) <= 5]
for cell in rng.sample(near_crash, min(2, len(near_crash))):
    place("rock", cell)

place("crate", crate_cell, storage=[
    {"id": "water_bottle", "data": {"water": "sealed"}},
    {"id": "water_bottle", "data": {"water": "sealed"}},
    {"id": "water_bottle", "data": {"water": "sealed"}},
    {"id": "water_bottle", "data": {"water": "sealed"}},
    {"id": "drink_can", "count": 4},
    {"id": "snack", "count": 4},
    {"id": "life_vest"},
])
place("suitcase", suitcase_cell, storage=[
    {"id": "clothes", "count": 6, "data": {"wet": True}},
    {"id": "blanket", "count": 2, "data": {"wet": True}},
    {"id": "blanket"},
    {"id": "glasses"},
    {"id": "football"},
])
place("castaway", start,
      worn={"body": "shirt", "layer": "life_vest", "legs": "jeans", "feet": "sneakers", "wrist": "watch"},
      carry=[{"id": "phone", "data": {"battery": 100}}])

# Plane debris along the beach near the crash; the first-aid kit washes up later.
debris_items = [
    [{"id": "aluminium_sheet"}, {"id": "seat_belt", "count": 2}],
    [{"id": "cable", "count": 2}, {"id": "aluminium_sheet"}],
    [{"id": "seat_belt"}, {"id": "cable"}],
    [{"id": "aluminium_sheet"}],
    [{"id": "cable"}, {"id": "seat_belt"}],
]
shore = sorted((cell for cell in beach if cell not in taken and 3 <= distance(cell, crash) <= 10),
               key=lambda cell: distance(cell, crash))
piles = []
step = max(1, len(shore) // (len(debris_items) + 1))
for i, items in enumerate(debris_items):
    cell = shore[(i + 1) * step % len(shore)]
    taken.add(cell)
    piles.append({"cell": list(cell), "items": items})
washup = next(cell for cell in sorted(beach, key=lambda cell: -distance(cell, crash))
              if cell not in taken and distance(cell, crash) <= 14)

# Shallow water: the first hex of sea and lagoon along low shores. Under cliffs the water is
# deep straight away.
for cell in cells:
    if terrain[cell] in ("water", "lagoon") and any(
            terrain[n] not in ("water", "lagoon", "cliff", "shallow", "reef") and heights.get(n, 0) == 0
            for n in neighbors(*cell)):
        terrain[cell] = "shallow"

# --- Checks: what matters can be reached; the plateau only through the trees.
trees = {tuple(o["cell"]) for o in objects if o["type"] == "tree"}
# Palms and pandanus are trees too: they can't be walked through.
blockers = {tuple(o["cell"]) for o in objects if o["type"] in ("tree", "palm", "pandanus")}


def reach(blocked):
    def walkable(cell):
        return terrain[cell] not in ("water", "fresh_water", "cliff", "lagoon") and cell not in blocked

    found = {start}
    queue = deque([start])
    while queue:
        cell = queue.popleft()
        for n in neighbors(*cell):
            if n not in found and walkable(n) and abs(heights.get(n, 0) - heights.get(cell, 0)) <= 1:
                found.add(n)
                queue.append(n)
    return found


with_trees = reach(blockers)
without_trees = reach(blockers - trees)
assert slope in with_trees, "the long way up is blocked"
# The short way: open once its own trees are chopped, and only then (the long way left aside).
def fewest_chops(closed):
    """The fewest trees to chop to get from outside the wall to the slope (the long way's
    entrance closed), by the cheapest way."""
    best = {slope: 0}
    queue = deque([slope])
    while queue:
        cell = queue.popleft()
        for n in neighbors(*cell):
            if terrain[n] in ("water", "fresh_water", "cliff", "lagoon") or n in closed                     or abs(heights.get(n, 0) - heights.get(cell, 0)) > 1:
                continue
            cost = best[cell] + (1 if n in blockers else 0)
            if cost < best.get(n, 99):
                best[n] = cost
                if n in blockers:
                    queue.append(n)
                else:
                    queue.appendleft(n)
    return min(d for cell, d in best.items() if cell not in blockers and cell not in ways
               and cell not in mountain and mountain_distance(cell) > WALL_DEPTH + 1)


# The long way: only from its start on the north shore.
assert slope not in reach(blockers | set(long_way[:LONG_WAY_ENTRANCE])), "the long way can be joined from the side"
# Next to the long way's start the wall can't be thick (the start stays open), and chopping there
# gains nothing: so the long way counts as entered only past its first WALL_DEPTH hexes.
entrance = set(long_way[:LONG_WAY_ENTRANCE + WALL_DEPTH])
# No way in needs fewer chops than the short way (by the lagoon the shallows come close to the
# slope, so the wall there can't be WALL_DEPTH thick).
assert fewest_chops(entrance) >= SHORT_WAY_TREES, "a way in with fewer chops than the short way"
long_only = set(long_way) - {slope_foot}
assert slope not in reach(blockers | long_only), "the short way is open without an axe"
assert slope in reach((blockers - set(short_trees)) | long_only), "the short way is blocked"
assert any(n in without_trees for n in neighbors(*pool)), "the pool can't be reached"
assert cave in with_trees, "the cave can't be reached"
assert any(n in with_trees for n in neighbors(*crate_cell)), "the crate can't be reached"
islet = [cell for cell in cells if terrain[cell] == "sand" and math.dist(sketch(cell), ISLET) < 15]
assert islet and any(cell in with_trees for cell in islet), "the islet can't be reached over the reef"

# The bird cliffs: the mountain's cliffs over the lagoon (the ones nearest it).
lagoon_cells = [cell for cell in cells if terrain[cell] == "lagoon"]
bird_cliffs = sorted((cell for cell in mountain if terrain[cell] == "cliff"),
                     key=lambda cell: min(distance(cell, w) for w in lagoon_cells))[:4]
engine = nearest([cell for cell in cells if terrain[cell] == "grass_dark" and cell not in taken
                  and cell in with_trees], ENGINE)
place("engine", engine)
# The statue (the Dr. Stone nod) in the middle of the islet.
statue = min(islet, key=lambda cell: sum(distance(cell, other) for other in islet))
place("statue", statue)
place("cave", cave, storage=[{"id": "rusty_blade"}])
# The easter eggs: the hatch in a quiet patch of grass, the burned rum barrels on the south-east
# beach, the treasure map's X under a palm by the hill, and the map itself washing up some day.
hatch = nearest([cell for cell in cells if terrain[cell] == "grass" and cell not in taken and cell not in reserved
                 and cell in with_trees and distance(cell, start) > 12], HATCH)
place("hatch", hatch)
rum = nearest([cell for cell in beach if cell not in taken and cell not in reserved and distance(cell, crash) > 8], RUM)
place("rum_barrels", rum)
treasure = nearest([cell for cell in cells if terrain[cell] in ("grass", "sand") and cell not in taken
                    and cell not in reserved and cell in with_trees], TREASURE)
map_cell = rng.choice(driftwood)
map_day = rng.randint(4, 8)
wreck = nearest([cell for cell in cells if terrain[cell] == "water"], WRECK)

# --- Write the map.
data = {
    "legend": {letter: name for name, letter in LETTERS.items()},
    "terrain": ["".join(LETTERS[terrain[(c, r)]] for c in range(COLS)) for r in range(ROWS)],
    "_heights": "Height of each hex in half-levels: 0 ground, 1 slope, 2 a plateau and the cliffs around it. One half-level is a walkable step.",
    "heights": ["".join(str(heights.get((c, r), 0)) for c in range(COLS)) for r in range(ROWS)],
    "_water_risk": "Chance that untreated fresh water makes you sick.",
    "water_risk": 0.1,
    "objects": objects,
    "piles": piles,
    "washups": [{"day": 2, "hour": 7, "cell": list(washup),
                 "items": [{"id": "first_aid_kit", "data": {"uses": 5}}],
                 "message": "Something washed up on the shore."},
                {"day": map_day, "hour": 9, "cell": list(map_cell),
                 "items": [{"id": "bottle_map", "data": {"x": list(treasure)}}],
                 "message": "Something washed up on the shore."}],
    "_places": "Where the special places are (docs/design/island.md), for the steps that fill them.",
    "places": {
        "start": list(start), "crash": list(crash), "slope": list(slope), "summit": list(summit),
        "pool": list(pool), "cave": list(cave), "engine": list(engine), "wreck": list(wreck),
        "tide_pools": [list(c) for c in cove], "bird_cliffs": [list(c) for c in bird_cliffs],
        "driftwood": [list(c) for c in driftwood], "islet": [list(c) for c in islet],
        "hatch": list(hatch), "rum": list(rum), "treasure": list(treasure),
    },
}
with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    json.dump(data, f, indent="\t")
    f.write("\n")

print("\n".join(data["terrain"]))
print("start %s, slope %s, summit %s, pool %s, cave %s, engine %s, wreck %s" % (start, slope, summit, pool, cave, engine, wreck))
counts = {}
for o in objects:
    counts[o["type"]] = counts.get(o["type"], 0) + 1
print("objects:", counts)
print("terrain:", {t: sum(v == t for v in terrain.values()) for t in LETTERS})
print("long way %d hexes from %s, short way %d hexes with %d trees" % (len(long_way), north_end, len(short_way), len(short_trees)))
print("wall %d trees, driftwood %d hexes, islet %d hexes, bird cliffs %d" % (len(wall), len(driftwood), len(islet), len(bird_cliffs)))
print("walk from start to the summit, axe in hand: about %d steps" % distance(start, summit))
