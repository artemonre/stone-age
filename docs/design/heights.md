# Heights and mountains

Status: **built (v1)**.

Mountains are **raised ground**, not single peaks: a plateau whose edges are **cliff walls**. The walls can't be climbed (maybe later, with tools), but there is a way up somewhere: a **slope**. Walking around to it and up, the character is **on the mountain**.

## How it works

- Every hex has a **height in half-levels**: 0 is the ground, 1 a slope, 2 a plateau one level up, 4 a level higher.
- A step of **one half-level** is walkable; **two or more** is a cliff wall. Pathfinding only uses walkable steps, so the way up is found automatically.
- A raised hex is drawn as its normal tile **lifted up** (6 px per half-level) with a **rock wall** under it down to the ground. It sorts by its ground position, like trees and characters, so it hides what is behind it.
- Characters and objects on raised hexes are **drawn lifted** too; walking up or down a slope lifts the character smoothly.
- **Taps** find the raised hex the player actually sees.
- **See-through**: raised ground higher than the character, and trees, turn see-through when they stand in front of the character.
- Actions only reach hexes one can step to: nothing is used across a cliff.
- A **lean-to** leans on a tree or a **cliff wall** rising next to it ([shelter](shelter.md)).

## Map format

The map file has a `heights` grid next to the terrain grid, one digit per hex in half-levels.

## Later

- Climbing with tools; falling (injuries, M4 dangers).
- Higher mountains, caves, views from high ground (seeing further: fog of war, signals for the bold rescue).
