# The endings (M5)

Status: **being built** (M5). Built: the fire stages and smoke, the search plane, signs in the sand, the bold rescue, the end screens (steps 2, 6, 7). Still to build: the wind, the raft and its quest.

## Ending 1: the bold rescue (hidden)

Agreed 2026-11-22. No hints anywhere (quests, tips, codex): only the world itself.

### The search (days 1–5)

- A **search plane** passes once or twice a day, at random hours **by day only**, always far
  away. A pass lasts about **30 minutes**: it is heard coming, crossing and fading.
- Hearing it: a **card that stops the work and the time** ("A distant drone… an engine?"),
  explaining nothing. By the open sea it is also seen, a dot crossing the sky.
- After day 5 it never comes again.

### The fire in three stages (changes today's fireplace)

| Stage | Made | What it is | Burnt out |
|---|---|---|---|
| **Fire** | Lit right on the ground, no stones | Small: holds little fuel, rain puts it out easily; cooks and boils | Can be lit again |
| **Campfire** | A fire fed to the full → **Upgrade**: a ring of stones and a few firewood | Today's fireplace: holds more, steadier, keeps warm embers | Can be lit again |
| **Bonfire** | A campfire fed to the full → **Upgrade**: a few logs (about 3), about 10 min | Huge and bright, eats firewood fast (a full load lasts about an hour) | Only the campfire ring is left: lit again as a campfire |

- The empty stone ring built first goes: one makes a fire, then makes it better.
- Called **Bonfire** (2026-11-23): a natural name, just a bigger fire; it doesn't say "be seen".
  The upgrade is always there, unexplained. How the codex explains signal fires: decided later.

### Smoke: green leaves

- **Add green leaves** to any burning fire: thick white smoke for about 20 minutes. Only fresh
  palm leaves smoke (gathered less than about a day ago); dry ones just burn.
- Real: by day a fire is seen by its smoke, not its flames. Useful later too (signals in Part 2).

### Signs in the sand (instead of an "SOS sign")

Agreed 2026-11-23: hidden, but natural. Nothing in the Build window says SOS.

1. **Draw in the sand**: a new action in an open sand hex's menu (with a stick, a few minutes).
   One picks what to draw: **SOS**, **HELP**, a heart, a smiley, tally marks of the days. The
   tide or rain washes it away; from the air it can't be seen (a stick line is too faint).
2. **Make it bolder**: an action only on a drawing: a site filled trip by trip with stones or logs
   (about 30 stones, or 6 logs, or a mix; a log counts as 5 stones). Done, it is a big lasting
   sign. It can be **taken apart** again for its logs and stones. A storm scatters part of it,
   and so does the high tide on the flooded strip of beach: then it needs topping up.
3. From the air: **SOS or HELP** in stones about **25%** per pass; **any other big shape** about
   **10%** (a large regular shape looks man-made from above); a drawing without stones **0%**.

### The chances

Each pass checks what is signalling at any moment during it; several signals each have their chance.

| Signal | Morning | Midday and afternoon (sun glare) | Last 2 h before sunset |
|---|---|---|---|
| Bonfire | 50% | 35% | 70% |
| Bonfire with smoke | 70% | 55% | 85% |
| Smoke from a campfire | 20% | 20% | 20% |
| SOS or HELP in stones | 25% | 25% | 25% |
| Another shape in stones | 10% | 10% | 10% |

- **At night** there are no passes, but a bonfire burning after sunset on a search day has
  about **25%**, once per night ("someone late on duty").
- **In the open**: a fire under or next to trees has half the chance (the smoke spreads under
  the canopy).
- A failed signal costs only what it took: the pyre, the time, the strength and the firewood.
- All numbers to be tuned.

### When it works

Decided right at the pass, but **nothing shows then**: the player learns it only **the next
morning**, when the boat has come (changed 2026-11-23). At sunrise (or on waking), the text
screens: "At dawn, an engine. Not in the sky this time: a boat is coming around the reef, and the
people on it are waving." Then the end screen.

## The end screens (agreed 2026-11-23)

Every ending: a few short text screens on black (tap to go on), then the end screen.

| Ending | Text screens | End screen |
|---|---|---|
| Bold rescue | Dawn, a boat around the reef (above) | "Rescued" |
| Raft, well prepared | Days at sea, the sail holding, a container ship's horn | "Rescued at sea" |
| Raft, barely | Weeks adrift, thirst and sunburn, a fishing boat just in time | "Rescued, barely" |
| Raft, no water | Either way, with the 1% | "Lost at sea" (or the rare rescue) |
| Death on the island | Today's, reworked in the same style | "The island won" |

- The end screen: the **days survived**, a few plain numbers (discoveries made, fish caught, the
  share of the island explored), and **New game**. The saved game is deleted.
- Maybe later: the endings found so far (to think about).
- Texts are first drafts.

## The days

No counter on the screen. The **first line of the Codex**, without a title: **tally marks**, one
per day, in groups of five (four strokes and a line across). A tap on them says it plainly: "12
days on the island."

## Balancing and debug tools

After everything is built: full playthroughs to tune the numbers. **Debug tools**, only in debug
builds: skip to day N, a storm now, turn the wind, a plane pass now, give items.

### First check (M5 step 12, 2026-11-24): what the numbers add up to

Checked by simulation and arithmetic; the real tuning waits for full playthroughs on the phone.

- **Search passes**: about 6–7 in all (one or two a day, two at least 2 hours apart).
- **A sign in stones** (SOS or HELP) finished on day 1, above the tide line: about 80% to be
  seen over the search days (25% a pass); 2 of 4 simulated runs ended in a rescue. Finished on
  day 3: about 55%. On the strip the high tide covers it loses its boldness at the first flood
  (30% scattered), so it must be topped up or built higher up. To watch in the play-test: it may
  be too easy once found (30 stones is about a day of gathering).
- **A bonfire with smoke** lit when the plane is heard: 55–85% on that pass. It needs a campfire
  fed to the full, 3 logs and 3 fresh leaves ready, and 10 minutes: the pass lasts 30.
- **The raft**: the island has enough of everything. Pandanus leaves: 16 at once on the two
  trees (the sail takes 12), more as they grow back. Water for 10 days: the four sealed bottles
  (6 days) and about 9 coconuts, or the metal roof (4 days of rain) and fewer coconuts. Food for
  7 days: about 7 coconuts or 7 smoked fish (coconuts count for both).
- **The wind** blows off the shore about 30% of the time, in spells of 12–30 hours, about every
  three days; high tide comes twice a day, so a chance to leave comes every few days.
- **The raised hut**: about 5 logs, 10 branches, 4 ropes and 20 leaves; the upgrade is cheaper.

## Ending 2: the raft escape (guided)

Agreed 2026-11-22. The quests show the way (see Quests).

### The raft

- A **site on the shore** (a beach hex next to the sea), filled trip by trip like a sign in the sand.
- **The deck**: about 8 logs lashed with about 6 ropes (more rope, sturdier).
- **A mast** (a straight log) and **a sail woven from pandanus leaves** (real: Pacific voyagers
  sailed on pandanus mats).
- **A steering oar**: a branch and a split log.
- **A roof against the sun: required** (we're smart: no open sea without shade). Palm leaves, or
  the **aluminium sheet**, which also **catches rain at sea** (extra days of water; Steven Callahan
  lived 76 days adrift partly on caught rain). The sheet is no sail: too small, heavy up high,
  can't be lowered in a squall.

### Supplies

- Loaded into the raft's storage and counted as **days of water** and **days of food**.
- Water: filled bottles, whole green coconuts (they keep for weeks). Food: smoked fish, coconuts,
  pandanus fruit. A spear on board: fishing at sea counts a little.

### Leaving: wind and tide

- The trade wind blows from the south-east, onto the island. Now and then (more often around
  storms) it turns and blows **off the shore** for a day or so. **Observe** on the sea tells the
  wind.
- Leave at **high tide** with the **wind off the shore**. At a wrong moment the surf throws the raft
  onto the reef: it breaks (some logs and rope lost), you wash ashore bruised, and rebuild. Not the
  end.
- Start with the quest's hint and Observe; see in the play-test whether it's enough.

### The voyage

No sea phase: a few illustrated text screens; the story depends on what was prepared:
- **well prepared** (10+ days of water, food, sail, roof): a short voyage, a container ship;
- **barely**: weeks adrift, thirst and sunburn, a fishing boat just in time;
- **no water at all**: allowed (the quest warns "You'd never make it without water"); about **1%**
  of rescue (a few days without water is survivable, enough to get past the horizon and be seen),
  otherwise lost at sea.

## Quests

Agreed 2026-11-22. Only the raft line (and the tutorial); the bold rescue stays without hints.

- **Starts when the tutorial ends** (the tutorial: onboarding, where to start and what's going on).
  A thought card: "Not dying here is good. But if I want my life back, I'll have to leave this
  place."
- **Steps partly in order, partly in parallel**, each with a short hint; a step's hint may open
  the discovery it needs:
  1. **The raft deck** (logs and rope; opens the raft site in the Build window). Then, in parallel:
     - **a mast and a sail** ("Pandanus leaves are long and tough: woven into a mat, they'd catch
       the wind.");
     - **a roof** ("Weeks under the open sun would kill me faster than thirst.");
     - **a steering oar**;
     - **supplies** ("Water: 4 of 10 days · Food: 6 of 7 days"; "You'd never make it without water.").
  2. When all of those are done: **wind and tide** ("The wind blows onto the island. I need it to
     blow out to sea, and a high tide to clear the reef."); **Set sail** on the raft.
- A finished step: a log message ("Quest: the raft deck is ready.").
- No arrows or markers on the map.
- **Data-driven**: `quests.json`; each step has a condition (built, a stage reached, supplies
  counted, wind and tide), a hint, what it opens, and the steps it waits for.

### Where it shows

- A **Quests tab** in the character window.
- The character window changes a little: the **tabs on a row of their own**, and **Close as an icon
  button**, maybe outside the window's frame.
- **On the main screen**: the current steps in short, somewhere under the health; a tap opens the
  Quests tab. Placement to be tried.
