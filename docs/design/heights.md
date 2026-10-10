# Heights and mountains

Status: **built (v1)**, placeholder art.

Mountains are **raised ground ringed by cliffs**. A **cliff** is a whole hex of rock: it can't be walked on or climbed (maybe later, with tools). There is a way up somewhere, a **slope**: a gap in the ring of cliffs. Walking around to it and up, the character is **on the mountain**.

Everything is drawn flat. Whole-hex cliffs were chosen over thin walls on hex edges because they are readable and tappable on a phone screen, and their art fits inside a hex with no zigzag.

## How it works

- Every hex has a **height in half-levels**: 0 is the ground, 1 a slope, 2 a plateau one level up (and the cliffs around it).
- **Cliff hexes** are impassable. Each cliff's **face** looks down to its **lower** neighbours (drawn as a dark rock face with a shadow); its **top** joins the plateau (a light rim).
- A step of one half-level is walkable, so the slope connects the ground and the plateau; pathfinding finds the way up automatically.
- **At the foot of a cliff** (on its face side), the character can **gather stones** and build a **lean-to** against it ([shelter](shelter.md)). On the plateau, next to the top of a cliff, the lean-to has nothing to lean on.
- Actions don't reach across height steps, except that a cliff can be touched from beside it.
- Menus say **Cliff**, **Mountain · stone** (on the plateau) or **Slope · grass**.

## Map format

The map file has a `heights` grid next to the terrain grid, one digit per hex in half-levels. Cliff hexes use the terrain letter `c` and the height of the plateau they ring.

## Art

Cliff hexes are pixel art generated per hex from which sides look down: a rough rock top with boulders, rock walls with strata hanging below the sides whose lower neighbour is in front, a dark edge where the cliff drops away behind, light from the upper left like the trees. The plateau gets the same rock, smoother and lighter, so the mountain reads as one raised mass while walkable and impassable hexes stay distinct.

These are still placeholder drawings. Real art needs cliff tiles for the directions the face can look (autotiling by which neighbours are lower), plus corners, and mountain-core tiles for big ranges.

## Later

- Climbing with tools; falling (injuries, M4 dangers).
- Higher mountains (several levels), caves in cliff faces, views from high ground (seeing further: fog of war, signals for the bold rescue).
