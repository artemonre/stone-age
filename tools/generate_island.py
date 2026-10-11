"""Generates the Castaway island map: data/maps/island.json.

Run from the project folder:  python tools/generate_island.py
The same seed always gives the same island. The layout:
- the crash site on the south-west beach (crate, suitcase, debris, the castaway);
- the north-east part of the island is a mountain: a plateau whose edge is cliffs all round,
  dropping straight into the sea along the coast, with one slope up;
- the island's only fresh water, a spring on the plateau near the top of the slope.
"""
import json
import math
import random
from collections import deque

SEED = 7
COLS = 23
ROWS = 40
OUT = "data/maps/island.json"

LETTERS = {"grass": "g", "grass_dark": "h", "sand": "s", "water": "w",
           "fresh_water": "f", "dirt": "d", "stone": "r", "cliff": "c", "shallow": "l"}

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


# --- Smooth noise for the coastline and the forests.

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


coast = make_noise(90)
forest = make_noise(70)
patches = make_noise(45)

cells = [(c, r) for r in range(ROWS) for c in range(COLS)]
terrain = {}
heights = {}

# Island shape: an ellipse with a noisy coastline.
cx, cy = pixel(COLS // 2, ROWS // 2)
for cell in cells:
    x, y = pixel(*cell)
    d = ((x - cx) / 235) ** 2 + ((y - cy) / 300) ** 2
    terrain[cell] = "grass" if d < 0.82 + coast(x, y) * 0.35 else "water"
for cell in cells:
    c, r = cell
    if c in (0, COLS - 1) or r in (0, ROWS - 1):
        terrain[cell] = "water"

# Beaches: land touching the sea, a bit wider in places.
for cell in cells:
    if terrain[cell] != "water" and any(terrain[n] == "water" for n in neighbors(*cell)):
        terrain[cell] = "sand"
for cell in cells:
    if terrain[cell] == "grass" and any(terrain[n] == "sand" for n in neighbors(*cell)) \
            and patches(*pixel(*cell)) > 0.72:
        terrain[cell] = "sand"

# A wide beach along the south and south-east coast: 3 hexes in the middle of that stretch,
# 2 towards its ends. Measured as hex distance from the sea.
to_sea = {cell: 0 for cell in cells if terrain[cell] == "water"}
queue = deque(to_sea)
while queue:
    cell = queue.popleft()
    for n in neighbors(*cell):
        if n not in to_sea:
            to_sea[n] = to_sea[cell] + 1
            queue.append(n)
WIDE_BEACH_FROM, WIDE_BEACH_TO = 15.0, 120.0 # degrees, 0 = east, 90 = south
for cell in cells:
    if terrain[cell] == "water":
        continue
    x, y = pixel(*cell)
    angle = math.degrees(math.atan2(y - cy, x - cx))
    if WIDE_BEACH_FROM <= angle <= WIDE_BEACH_TO:
        middle_of_stretch = (WIDE_BEACH_FROM + WIDE_BEACH_TO) / 2
        width = 3 if abs(angle - middle_of_stretch) < (WIDE_BEACH_TO - WIDE_BEACH_FROM) / 4 else 2
        if to_sea[cell] <= width:
            terrain[cell] = "sand"

# Forests and bare patches inland.
for cell in cells:
    if terrain[cell] != "grass":
        continue
    x, y = pixel(*cell)
    if forest(x, y) > 0.62:
        terrain[cell] = "grass_dark"
    elif patches(x + 500, y) > 0.78:
        terrain[cell] = "dirt"

# The mountain is the north-east part of the island: all land near the north-east centre.
# Its edge is cliffs all round, also along the coast (no beach there); the rest is the plateau.
peak = (16, 9)
MOUNTAIN_RADIUS = 6
mountain = {cell for cell in cells if terrain[cell] != "water" and distance(cell, peak) <= MOUNTAIN_RADIUS}
for cell in mountain:
    heights[cell] = 2
    edge = any(n not in mountain for n in neighbors(*cell))
    if edge:
        terrain[cell] = "cliff"
    else:
        terrain[cell] = "stone"
# Rocky ground at the foot of the mountain.
for cell in cells:
    if cell not in mountain and distance(cell, peak) <= MOUNTAIN_RADIUS + 2 \
            and terrain[cell] in ("grass", "grass_dark", "dirt") and rng.random() < 0.3:
        terrain[cell] = "stone"

# The way up: the cliff facing the middle of the island becomes a slope.
middle = (COLS // 2, ROWS // 2)
ring = [cell for cell in cells if terrain[cell] == "cliff"
        and any(n in mountain and terrain[n] != "cliff" for n in neighbors(*cell))
        and any(n not in mountain and terrain[n] != "water" for n in neighbors(*cell))]
slope = min(ring, key=lambda cell: distance(cell, middle))
terrain[slope] = "grass"
heights[slope] = 1

# The only fresh water: a spring on the plateau, two hexes from the top of the slope.
plateau = [cell for cell in mountain if terrain[cell] != "cliff"]
near_slope = [cell for cell in plateau if distance(cell, slope) == 2
              and all(terrain[n] != "cliff" for n in neighbors(*cell))]
spring = min(near_slope, key=lambda cell: distance(cell, peak))
terrain[spring] = "fresh_water"
crash_corner = (2, ROWS - 6)

# --- Objects.
objects = []
taken = set()


def place(kind, cell, **extra):
    taken.add(cell)
    objects.append({"type": kind, "cell": list(cell), **extra})


# The crash site: the beach cell nearest the south-west corner.
beach = [cell for cell in cells if terrain[cell] == "sand"]
crash = min(beach, key=lambda cell: distance(cell, crash_corner))
around = sorted((n for n in neighbors(*crash) if terrain[n] in ("sand", "grass")),
                key=lambda cell: distance(cell, middle))
start, crate_cell = around[0], crash
# The suitcase lies on the open beach, not up among the trees.
suitcase_cell = next((cell for cell in around[1:] if terrain[cell] == "sand"), around[1])


def in_front(cell):
    """Hexes drawn over this one (lower on screen): nothing tall may stand there."""
    c, r = cell
    return [n for n in neighbors(c, r) if pixel(*n)[1] > pixel(c, r)[1]]


# Keep the way up and the plateau's centre free of trees and rocks.
reserved = {spring, slope, start, crate_cell, suitcase_cell, peak, *neighbors(*slope), *neighbors(*spring),
            *in_front(suitcase_cell), *in_front(crate_cell), *in_front(start)}
for cell in cells:
    if cell in reserved or distance(cell, crash) <= 2 or terrain[cell] in ("water", "sand", "cliff", "fresh_water", "shallow"):
        continue
    if terrain[cell] == "stone" and heights.get(cell, 0) == 0 and rng.random() < 0.25:
        place("rock", cell)
    elif terrain[cell] == "grass_dark" and rng.random() < 0.5:
        place("tree", cell)
    elif terrain[cell] in ("grass", "dirt") and rng.random() < 0.06:
        place("tree", cell)
    elif terrain[cell] == "stone" and heights.get(cell, 0) == 2 and rng.random() < 0.15:
        place("tree", cell)

# Coconut palms line the coast: on the beach edge and the grass just behind it, never on the
# mountain. A few stand close to the crash site.
def coastal(cell):
    if terrain[cell] == "sand":
        return any(terrain[n] in ("grass", "grass_dark", "dirt") for n in neighbors(*cell))
    if terrain[cell] in ("grass", "grass_dark", "dirt") and heights.get(cell, 0) == 0:
        return any(terrain[n] == "sand" for n in neighbors(*cell))
    return False


palm_spots = [cell for cell in cells if coastal(cell) and cell not in reserved and cell not in taken
              and distance(cell, crash) >= 2]
for cell in palm_spots:
    if rng.random() < 0.3:
        place("palm", cell)
near_palms = [cell for cell in palm_spots if cell not in taken and distance(cell, crash) <= 4]
for cell in rng.sample(near_palms, min(2, len(near_palms))):
    place("palm", cell)

# Stones scattered along the coast everywhere, and a couple close to the crash site,
# so the first fireplace doesn't need a trip to the mountain.
for cell in beach:
    if cell not in reserved and cell not in taken and distance(cell, crash) >= 2 and rng.random() < 0.07:
        place("rock", cell)
near_crash = [cell for cell in beach if cell not in reserved and cell not in taken and 3 <= distance(cell, crash) <= 5]
for cell in rng.sample(near_crash, 2):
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
])
place("castaway", start,
      worn={"body": "shirt", "layer": "life_vest", "legs": "jeans", "feet": "sneakers", "wrist": "watch"},
      carry=[{"id": "phone", "data": {"battery": 100}}])

# Plane debris scattered along the beach near the crash; the first-aid kit washes up later.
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

# --- Check: everything that matters can be reached on foot from the start.
blocking = {tuple(o["cell"]) for o in objects if o["type"] == "tree"}
# Rocky shore (shellfish) near the crash: at least two stones right at the water's edge.
waterside = [cell for cell in beach if cell not in taken and cell not in reserved
             and any(terrain[n] == "water" for n in neighbors(*cell)) and 3 <= distance(cell, crash) <= 7]
for cell in rng.sample(waterside, min(2, len(waterside))):
    place("rock", cell)


def walkable(cell):
    return terrain[cell] not in ("water", "fresh_water", "cliff") and cell not in blocking


reached = {start}
queue = deque([start])
while queue:
    cell = queue.popleft()
    for n in neighbors(*cell):
        if n not in reached and walkable(n) and abs(heights.get(n, 0) - heights.get(cell, 0)) <= 1:
            reached.add(n)
            queue.append(n)
lost = [cell for cell in plateau if cell != spring and cell not in reached and cell not in {tuple(o["cell"]) for o in objects}]
assert len(lost) <= 2, "parts of the plateau can't be reached: %s" % lost
assert any(n in reached for n in neighbors(*spring)), "the spring can't be reached"
assert any(n in reached for n in neighbors(*crate_cell)), "the crate can't be reached"
unreached = [cell for cell in cells if walkable(cell) and cell not in reached]

# Shallow water: the first hex of sea along low shores, where one can wade in. Under the
# cliffs the sea is deep straight away.
for cell in cells:
    if terrain[cell] == "water" and any(terrain[n] not in ("water", "cliff", "shallow") and heights.get(n, 0) == 0
                                        for n in neighbors(*cell)):
        terrain[cell] = "shallow"

# --- Write the map.
data = {
    "legend": {letter: name for name, letter in LETTERS.items()},
    "terrain": ["".join(LETTERS[terrain[(c, r)]] for c in range(COLS)) for r in range(ROWS)],
    "_heights": "Height of each hex in half-levels: 0 ground, 1 slope, 2 a plateau and the cliffs around it. One half-level is a walkable step.",
    "heights": ["".join(str(heights.get((c, r), 0)) for c in range(COLS)) for r in range(ROWS)],
    "_water_risk": "Chance that untreated fresh water makes you sick. Spring water is cleaner than a stream.",
    "water_risk": 0.1,
    "objects": objects,
    "piles": piles,
    "washups": [{"day": 2, "hour": 7, "cell": list(washup),
                 "items": [{"id": "first_aid_kit", "data": {"uses": 5}}],
                 "message": "Something washed up on the shore."}],
}
with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    json.dump(data, f, indent="\t")
    f.write("\n")

print("\n".join(data["terrain"]))
print("start %s, crash %s, slope %s, spring %s, peak %s" % (start, crash, slope, spring, peak))
print("palms %d, shallow hexes %d" % (sum(o["type"] == "palm" for o in objects), sum(t == "shallow" for t in terrain.values())))
print("trees %d, rocks %d, unreachable walkable hexes %d" % (
    sum(o["type"] == "tree" for o in objects), sum(o["type"] == "rock" for o in objects), len(unreached)))
print("mountain %d hexes: %d plateau, %d cliffs" % (len(mountain), len(plateau), len(mountain) - len(plateau)))
