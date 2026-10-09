# Game concept

Working title: **Stone Age**. The final name is still open, because "Stone Age" alone is already used by the Hans im Glück board game, Netmarble's StoneAge World and HYPERCELL's *Stone Age Survival: Tribal Game*.

A hobby project: a survival game for Android with light ads.

## Core idea

One main character survives in a prehistoric world and moves humanity forward through real historical milestones: fire, stone tools, pottery, copper, and eventually iron. Later in the game, the main character leads a half-autonomous tribe.

## Decided

| Topic | Decision |
|---|---|
| Engine | Godot 4 |
| Visual style | Simple pixel art on squashed flat-top **hex** tiles (2:1, isometric look) |
| Orientation | Portrait (HUD kept separate from the world so this can change later) |
| Pace | Tap a tile, the character walks there, then performs an action |
| Time model | **Action-time hybrid**: the world runs while the main character is busy and waits while they are idle. Actions cost game time (walk one hex ≈ 10 min, chop a tree ≈ 1 h). A "wait/rest" action lets time pass on purpose. Used for the first prototype |
| World | One long persistent world |
| Day/night and seasons | Yes |
| Main character | Drives most of the progression: discovers and unlocks things |
| Tribe (post-MVP) | Half-autonomous: automates common actions the main character has already discovered |
| Death | **Heir mechanic**: a tribe member becomes the new main character. On the solo island, death means the trial is failed |
| Modes | One set of systems. The solo island and the tribe on the big land only differ in resources and environment. The island works as a trial or first chapter |
| MVP | **The island only**: solo survival from the Paleolithic to about copper, ending with leaving the island |
| Ending (full game) | Era progression up to the Iron Age (steampunk is a possible far-future idea) |
| Art | AI-assisted pixel art plus manual cleanup for now, possibly a human artist later |
| Monetization | Ads, **rewarded ads only** (opt-in), and the game is balanced to be fun with zero ads. Must work fully offline |

## Realism principle

> Realistic enough to learn real milestones of humanity, without becoming "too much".

- **Real recipes, simplified execution.** *What* a milestone needs and unlocks is historically grounded. *How* it is done is a single action with a short animation, with no mini-games.
- **Codex.** Every discovery unlocks a short real-world encyclopedia entry, like the Civilopedia in *Civilization*.
- **Grounded facts to build on:**
  - People mostly did not live in caves. They lived in open-air huts made of branches, hides and grass, and on the Ice Age steppe even in mammoth-bone huts.
  - The "rule of threes" gives survival priorities: about 3 hours without shelter in harsh weather, 3 days without water, 3 weeks without food.
  - Solo survival is possible but fragile. A group shares food, warmth and night watch, and can hunt big game.
  - The island has no tin and too little fuel and manpower for real metalworking, so bronze and iron require the big land and the tribe.
  - Knowledge survives through culture: a bigger tribe is less likely to forget skills.
  - Metal needs a food surplus, which comes from farming. Bronze needs trade, because tin is rare.

## Open questions (decided at roadmap decision points)

- Survival needs. Candidates: warmth/shelter, water, food, rest
- Tech/discovery tree contents
- Handmade or procedurally generated maps, and map size
- Hunting and danger on hexes
- Story or lore vs pure sandbox
- Tutorial / onboarding
- Final name
- Languages
- Saving: local only, or cloud backup too
- Sound and music
