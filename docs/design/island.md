# The island, moving and seeing

Status: **M4, built 2026-10-22, finished 2026-11-19.** The Dr. Stone nod on the islet (the statue) built 2026-11-19.

## The island

- **One island for Castaway**, designed (made with the generator, then chosen and tuned). The
  generator stays for Part 2's big land.
- **Size about 35 × 60 hexes** (today 23 × 40).
- Like a real small tropical island (*Cast Away* was filmed on Monuriki, Fiji: under half a square
  kilometre, beaches with palms, a rocky hill with cliffs, grass and scrub, a cave, a lagoon and a
  reef; no stream, no jungle). So **no jungle and no bamboo**.
- Land: beach with coconut palms; **coastal scrub** (dense, slow to push through, blocks the view);
  grass on the slopes; patches of dry forest; the rocky hill and cliffs; **pandanus** (screw pine)
  for variety: leaves for weaving and roofs, an edible fruit.
- Water: **reef** (offshore, reachable at low tide: tides topic), **lagoon** inside it (calm, later
  fish traps), **tide pools** on rocky shores (crabs, shellfish). The pool on the plateau is the
  island's only fresh water source (see Layout).
- A **stream** only as a picture: a thin trickle drawn through hexes down from the spring, not a
  water hex (art, M6).
- **No clay** on the island (decided 2026-11-19): no pottery in Castaway.

## Layout (built 2026-10-22: `tools/generate_island.py`, places listed in the map's `places`)

- **Shape**: a rounded triangle: the north coast is the longest side, tilted about 15° (lower in the
  west, higher in the east); the south coast is short (about half the north coast), so the east
  coast runs diagonally from the south-east corner up to the mountain.
- **Start** (the crash beach) in the south-west corner; the **wreck** lies in the open sea off the
  south-west, a glimpse of it seen from the start.
- **The mountain** in the north-east corner, with a **rain-fed rock pool** on its plateau (more
  realistic than a spring on a summit; full in the wet season, shrinking in the dry season; clean
  water). Its sides facing the open sea (north, east) drop as cliffs into the sea; its south side
  drops into the lagoon (seabirds nest there).
- **Forest all around the mountain**, and a **wall of trees** at the way up. Two ways lead to the
  slope (changed 2026-10-30):
  - **the long way**, with no trees: from the north shore (west of the mountain) along the foot of
    the cliffs, about 15 hexes, walled by trees on its outer side, so it is entered only from the north;
  - **the short way**, straight through the forest south of the slope: tree, open, tree, open,
    the slope: 2 trees to chop with the axe (changed 2026-11-14 from 3).
  - The wall is 3 trees thick along both ways (2 by the lagoon, where the shallows come close), so
    nowhere is there a way in with fewer chops than the short way.
- **The lagoon** on the east side, between the mountain and the beach; the **reef** closes it off
  from the sea (walkable at low tide) and leads to a tiny **islet**, reachable only at low tide (a
  natural spot for a special place).
- **Coast**: sandy beaches from the start along the south and up the east side to the lagoon;
  rocky shores on the west and the north, up to the mountain.
- **Between start and mountain** (a couple of hours' walk): grass and scrub belts, patches of dry
  forest, palms along the shore.
- **Wind** from the **south-east**, as the trade winds blow south of the equator (the island is in
  the South Pacific, like *Cast Away*'s Fiji): that side gets the surf, the wind-bent scrub, most
  washed-up things and the storms' full force; the north-west is calmer.
- Later idea: digging a shallow hole behind the beach reaches a thin layer of slightly salty fresh
  water floating on the seawater underground (a real survival trick, a codex lesson).
- **A small hill** (4–6 hexes, can't be climbed) between the west shore and the mountain, with the
  cave (below).

## Special places (built 2026-10-22; the statue on the islet built 2026-11-19)

- **The cave** in the small hill: a dry shelter with no building, safe in storms; tally marks for
  days on the wall (*Cast Away*), and a **rusty skate blade** that can be cleaned and sharpened into a
  proper blade. Someone was here before: it covers the "old camp" idea.
- **The summit lookout**: the view from the top reveals a big part of the island, about 30–40
  hexes around: the lagoon and the islet for sure, but not the whole island.
- **Bird cliffs** over the lagoon: eggs, by climbing.
- **The islet: the statue** (the *Dr. Stone* nod, built 2026-11-19). Never explained. Old saved games get
  the statue too.
  - A stone statue stands on the islet. Its description: "A strangely lifelike stone statue of a
    young man, caught mid-stride, one arm raised as if about to explain something. Thin cracks run
    across its face. A stone swallow sits on its shoulder. Its fingers clutch a rolled-up papyrus."
    (The cracks and the swallow are the nods: petrified people crack like that, and the swallows
    were petrified too.)
  - **Take the papyrus** (an action on the statue, once): the papyrus goes into the inventory, and
    the description loses its last sentence.
  - **The papyrus** can be read (an item action): a hand-drawn sheet in Senku's style, arrows,
    sketches and notes in the margins, "100% guaranteed" at the bottom: the recipe for a
    **coconut telephone**. Reading it teaches the recipe (and adds a codex entry). For now its
    text shows on a card; the real drawing comes with the art (M6).
  - **The coconut telephone**: made from two coconut shell halves and a cord (rope or 2 cloth
    strips), with a sharp edge to make the holes (Make tab, 20 min). Using it: "You speak
    into the shell. Nobody answers. The stone swallow on the statue tilts its head." It does
    nothing else: just for fun.
- **A war relic**: a WWII plane's **engine, overgrown in the bush** (lost by a plane, no people);
  metal and a true codex story (Pacific islands are scattered with such remains).
- **Driftwood beach** on the windward south-east: wind and current pile up logs, planks, rope and
  bottles; logs before there is an axe.
- **Tide-pool cove** on the rocky west: crabs, shellfish, sea snakes resting at night.
- Easter eggs:
  - a **trapdoor** without any use, with the numbers 4 8 15 16 23 42 (*Lost*);
  - a **treasure map in a bottle** washing up on the driftwood beach on a random day; its X leads to
    a single coconut (*Treasure Island*);
  - **burned rum barrels**: charred staves around an old fire ring on a beach (*Pirates of the
    Caribbean*);
  - maybe more: a single footprint that isn't yours (*Robinson Crusoe*), a conch (*Lord of the
    Flies*).
- Later maybe: a **football** as a companion you can draw a face on (a *Hey Arnold!* head).

## Moving (built)

- A step takes **4 minutes** (a hex is about 200–250 m). Steps that open new hexes are slower.
  Light makes the night almost like the day. To be tuned:

  | Step | Day, or night with light | Night without light |
  |---|---|---|
  | Known ground | 4 min | 6 min |
  | Into the unknown | 6 min | 10 min |
- Wading stays twice as slow.
- Walking plays twice as fast on screen as other short actions (a step still costs its minutes).
- **How fast time runs on screen** depends on the length of the action: up to about 10 minutes (a
  step included) at **10 game minutes per real second**, so walking looks natural (a step about
  0.4 s); longer actions faster, up to **60 per second** (a night's sleep about 8 s, a 3-hour job
  3–4 s). Today it is a flat 40 per second. Interruptions and the hex menu pause anyway, so fast
  long actions don't need quick reactions. Starting values, to be tuned.
- The **real-time model** follows the same rule while the character acts; the only difference is
  that its time also runs while the character is idle, at a calm **10 per second** (today 20, and 4×
  during long actions: that fast-forward goes, the curve does its job).

## Seeing (built)

- At first nothing around is known. What has been seen stays drawn, like a map; changes
  (animals, a fire going out, things washed up) show only within sight.
- Sight: **3 hexes by day**, **2 at night with light**, **1 without**. Light: a lit fire (lights the
  hexes around it, so a camp shows at night), a **torch** (new: dry palm leaves or coconut husk on a
  stick, burns about an hour), the **phone's flashlight** (drains the battery fast). Trees and
  scrub block it: the first tree is seen, and the hex right behind it (changed 2026-11-14: the
  ground just behind a tree shows), but nothing beyond that. Height adds range
  (the plateau, a cliff top). All to be tuned, kept realistic.
- **The sea to the horizon**: by day, standing at the water's edge, one sees across the sea: in each
  direction where the next hex is water, a band three hexes wide (the straight line and the two
  beside it) out to the edge of the map, water only (land stops it).
- Hexes out of sight (known, but not seen now) offer no actions: what was there may be gone. A tap
  walks towards them.
- **Observe** works only on hexes within sight.

## Things washing up and washing away

- Finds on the beach over time, many in the first days after the crash (debris, bottles, rope, a
  net, a crate), then rarely, more again after a storm. Real castaways and today's remote beaches
  both know this well (also a codex entry about ocean plastic).
- Things left on the beach or in the shallows may be taken by the high tide or a storm (tides topic).

## Wild ginger (the tea, M4)

- Wild ginger grows across Pacific islands (people brought it long ago); ginger tea really eases an
  upset stomach.
- **Foraging**, like crabs and shellfish: wild ginger is a resource on hexes in the shade of dry
  forest and scrub; **Dig up ginger** by hand (faster with a sharp stone or stick); it grows back
  slowly. Other wild plants can use the same later (pandanus fruit).
- **The idea**: drinking cold water while cold (or while it's cold out) brings the thought of
  something hot to drink; seeing wild ginger (before or after) completes it: the idea of ginger tea.
- **The tea**: a new option in the fire's **Boil water** category, **Ginger tea**: boils water with
  the ginger in the container, which then holds "ginger tea" (like "rainwater"). Drinking it quenches
  thirst and speeds up recovery from an upset stomach. Warming comes with Part 2's warm drinks
  (ginger is a "warming" spice, so it fits then).
