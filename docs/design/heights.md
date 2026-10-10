# Heights and mountains

Status: **built (v1)**, placeholder art.

Mountains are **raised ground** whose edges are **cliffs**: rock walls that can't be climbed (maybe later, with tools). There is a way up somewhere, a **slope**; walking around to it and up, the character is **on the mountain**.

The world is **drawn flat**, like the cliff lines of top-down games: cliffs are rock walls drawn **along the hex edges** between levels, with the wall's face and shadow on the low side. No lifting of hexes or characters, so no picking tricks and almost nothing hidden behind walls.

## How it works

- Every hex has a **height in half-levels**: 0 is the ground, 1 a slope, 2 a plateau one level up, 4 a level higher.
- A step of **one half-level** is walkable; **two or more** is a cliff, drawn as a wall on that hex edge. A slope is simply a gap in the walls. Pathfinding only uses walkable steps, so the way up is found automatically.
- Actions only reach hexes one can step to: nothing is used across a cliff.
- A hex at least a full level up is **on the mountain** ("Mountain · stone" in menus); a half-level hex is a **slope**.
- A **lean-to** leans on a tree or a **cliff** rising next to it ([shelter](shelter.md)).
- Trees in front of the character turn see-through.

## Map format

The map file has a `heights` grid next to the terrain grid, one digit per hex in half-levels.

## Art

The walls are placeholder drawings. Real art needs wall pieces for the three edge directions (front, front-left/right, back), rounded corners and wall ends, with varied rock so the hex zigzag looks natural.

## Later

- Climbing with tools; falling (injuries, M4 dangers).
- Higher mountains, caves, views from high ground (seeing further: fog of war, signals for the bold rescue).
