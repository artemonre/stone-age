# Game concept

Working title: **Stone Age**. The final name is still open, because "Stone Age" alone is already used by the Hans im Glück board game, Netmarble's StoneAge World and HYPERCELL's *Stone Age Survival: Tribal Game*.

A hobby project: a survival game for Android with light ads.

## Two modes, one engine

The game has two **separate** modes. They are not connected by a story. They share the engine and systems (hex world, time model, needs, actions, crafting, codex) but differ in setting, knowledge, goal and scale.

| | **Castaway** (MVP) | **Stone Age life** |
|---|---|---|
| Inspiration | The film *Cast Away* | Real life in the Stone Age |
| Who | A **modern** person, stranded alone | A person **born** into the Stone Age |
| Where | A small uninhabited tropical island | A large continent with other people |
| Start | A few supplies from the crash, which run out or wear out ([list](design/crash-supplies.md)). **No knife, no lighter, no bag** | Nothing but what the land gives |
| Knowledge | Knows *what* things are, must work out *how* to make them by hand | Discovers and invents things for the first time |
| Social | Alone | Tribe, generations, neighbours |
| Seasons | Wet and dry season, storms | Four seasons, real winters |
| Dangers | Sun, dehydration, storms, injuries and infection, sharks, the occasional snake | Cold, predators, hunger in winter, other tribes |
| Technology | Primitive technology: fire, tools, fishing, shelter, perhaps pottery, a raft. No metals | Paleolithic → Neolithic → copper → bronze → iron |
| Death | Game over (restart) | **Heir mechanic**: a tribe member becomes the new main character |
| Goal | Two endings: a hidden **bold rescue** (first days only, luck, costs everything, no hints) and a guided **long raft escape** (quest line with hints) | Reach the Iron Age |
| Difficulty | The easier option of real survival | The real deal |

## Decided

| Topic | Decision |
|---|---|
| Engine | Godot 4 |
| Visual style | Simple pixel art on squashed flat-top **hex** tiles (2:1, isometric look) |
| Orientation | Portrait (HUD kept separate from the world so this can change later) |
| Pace | Tap a tile, the character walks there, then performs an action |
| Time model | **Action-time hybrid**: the world runs while the main character is busy and waits while they are idle. Actions cost game time (walk one hex ≈ 10 min, chop a tree ≈ 1 h). A "wait/rest" action lets time pass on purpose. Used for the first prototype |
| World | One long persistent world per playthrough |
| Day/night and seasons | Yes (seasons differ per mode, see above) |
| Survival needs | **Body temperature** (too hot or too cold), **water, food, rest**, plus **health**. Empty needs, sickness and injuries damage health. Sickness and injuries are *conditions* (status effects with a cause and a cure), not extra bars |
| Main character | Drives most of the progression: discovers and unlocks things |
| Tribe (Stone Age life) | Half-autonomous: automates common actions the main character has already discovered |
| MVP | **Castaway mode only** |
| Art | AI-assisted pixel art plus manual cleanup for now, possibly a human artist later |
| Monetization | Ads, **rewarded ads only** (opt-in), and the game is balanced to be fun with zero ads. Must work fully offline |

## Realism principle

> Realistic enough to learn real milestones of humanity, without becoming "too much".

- **Real recipes, simplified execution.** *What* something needs and unlocks is grounded in reality. *How* it is done is a single action with a short animation, with no mini-games.
- **Realistic, not real.** Close to reality, the way the manga *Dr. Stone* is: real ingredients and real recipes that teach something true, but not a simulation of every detail.
- **Fun first, never fiddly.** Educational and realistic, but the gameplay has to stay interesting and fun. When realism would add busywork, micromanagement or nerdy detail that doesn't make the game better, it is simplified or left out. Example: tools wear only from heavy work, so the game never becomes about remaking tools.
- **Codex.** Every discovery unlocks a short real-world encyclopedia entry, like the Civilopedia in *Civilization*. In Castaway mode it links survival skills to history ("What you just did, humans first did about 70,000 years ago") and tells real castaway and survival-at-sea stories (Selkirk, Pikelot, Kon-Tiki, Poon Lim, Callahan, Alvarenga).
- **Grounded facts to build on:**
  - The "rule of threes" gives survival priorities: about 3 hours without shelter in harsh weather, 3 days without water, 3 weeks without food.
  - People mostly did not live in caves. They lived in open-air huts made of branches, hides and grass, and on the Ice Age steppe even in mammoth-bone huts.
  - Solo survival is possible but fragile. A group shares food, warmth and night watch, and can hunt big game.
  - Knowledge survives through culture: a bigger tribe is less likely to forget skills.
  - Metal needs a food surplus, which comes from farming. Bronze needs trade, because tin is rare.
  - One person *can* reach primitive technology alone (the *Primitive Technology* YouTube channel shows it), but metals at a useful scale need many people.

## Open questions (decided at roadmap decision points)

- The list of conditions and how harsh they are (in Castaway mode heat and the sun may matter more than cold)
- Castaway: which crash supplies and how they wear out; tuning the bold rescue; what happens when the raft sets off badly prepared
- Tech/discovery trees for each mode
- Handmade or procedurally generated maps, and map size
- Hunting and danger on hexes
- How the two modes are presented: one game with two modes, or Castaway as the entry mode that unlocks the other
- Tutorial / onboarding
- Final name (it should fit both modes)
- Languages
- Saving: local only, or cloud backup too
- Sound and music
