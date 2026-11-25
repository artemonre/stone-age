# Roadmap

The game has two separate modes that share one engine:
- **Part 1: Castaway (MVP).** A modern person stranded alone on a tropical island, with a few crash supplies. Survive with what you have and what the island gives, until rescue or escape. The easier option of real survival. Released first.
- **Part 2: Stone Age life.** A person born into the Stone Age on a large continent: tribe, generations, farming, neighbours and metals, up to the Iron Age. The real deal. Released as an update to the same game.

See [docs/game-concept.md](docs/game-concept.md) for the big picture and [docs/design/](docs/design/) for how each system works.

The roadmap is milestone-based and has no dates. Each milestone ends with a playable build on a real phone. 🔶 marks a **decision point**: something we discuss and decide before or during that milestone.

## Principles

- **One game clock.** No system reads real-world time directly, so the time model can be changed by swapping what moves the clock forward.
- **Data-driven content.** Items, actions, discoveries and codex entries live in data files, not in code.
- **Separate the world from the HUD.** That keeps portrait/landscape a layout change, not a rewrite.
- **Offline first.** The game works without a network. Ads are an optional bonus that fails quietly.
- **Placeholder art first.** Gameplay never waits for final art.
- **Pixel-perfect rendering.** Nearest-neighbour filtering and integer scaling and zoom.
- **Save compatibility.** Save files carry a version number from the first save onward.
- **Characters, not "the player".** Every action is performed by a character. The main character is just the one controlled by taps. Tribe members in Part 2 then reuse the same actions through AI instead of new code.
- **Simulation that scales.** Castaway has one character and a small map, but systems should not assume that. Many actors, a bigger map and parts of the world simulated off screen come in Part 2.
- **Mode-specific content is data.** Setting, starting items, discoveries, dangers and goal are defined per mode in data files, so a mode is mostly content, not code.

---

# Part 1: Castaway (MVP)

---

## M0: Foundation ✅
- [x] Git repository and GitHub remote
- [x] Godot 4 project with a portrait, pixel-perfect viewport setup
- [x] Android export working: an empty project runs on a real phone
- [x] Folder structure for scenes, scripts, data and art
- [x] A first placeholder tile and character (taken from the concept mockups)

**Done when:** a blank Godot app built from the repo runs on the phone.

## M1: Hex prototype and time model ✅
Completed. The open decision points below are revisited after testing on the phone.

- [x] Squashed flat-top hex map rendered from data
- [x] Camera: drag to pan, pinch to zoom two integer steps per pinch (the zoom is the pixel scale; the default shows about 8 hexes across). The mouse wheel zooms on desktop
- [x] Tap a hex to walk there, with pathfinding around blocked hexes
- [x] Action menu when tapping a hex that offers actions (tree: gather branches or chop it down; fresh water: drink or fill a bottle). Actions can need items and remove objects
- [x] The menu floats above the hex (below it near the top of the screen) as a full-width row of equal buttons; each shows the tool icon (a hand for bare hands) above its text
- [x] HUD sized in dp (screen dpi / 160), like an Android app; the world keeps its whole-number pixel zoom
- [x] Thought bubble between the character and the hex it works on during long actions, with the action's icon and a progress bar
- [x] Game clock plus the action-time model: walking costs time, and the world advances only during actions
- [x] Two test actions: gather wood, drink water (fresh water only, not the sea)
- [x] Simple day/night tint driven by the clock
- [x] Debug overlay: clock, hex coordinates, FPS
- [ ] 🔶 **Time model experiment**: switch between action-time and real-time (with pause) in the HUD, try both on the phone for a few days, then confirm
  - Current direction (not final): **action-time is the main model**, balanced and tested; **real-time is an optional, harder mode** for players who prefer it
- [x] 🔶 **Zoom by buttons or by pinch**: pinch, one step per pinch
- [x] Real-time extras: 4× fast-forward during long actions (30+ game minutes); the clock is held during events, while the action menu is open, and while the app is in the background
- [ ] 🔶 **Time model as a player setting?** The switch itself is cheap. Keeping both costs roughly 10–20% extra per feature (dangers and AI need real-time rules, balance differs, everything is tested twice). The cheap way: balance for one main model and offer the other with the same numbers as the harder option. Decide after the experiment
- [x] 🔶 **Survival needs**: warmth, water, food and rest, plus **health**, which sickness and injuries attack (see M2)

**Done when:** you can walk around a hex island, act, and watch day turn into night.

## M2: Survival core ✅
Completed. Numbers are first guesses, to be tuned while playing.

- [x] Needs: body temperature (too hot or too cold), water, food, rest. Each drains over time; a need at its limit damages health ([design](docs/design/health.md))
- [x] **Health** and **conditions** with one shared mechanic (severity, worsens untreated, improves with treatment and rest). Start set: wound, infection, fracture, stomach illness, poisoned
- [x] Needs and health always on screen, condition icons next to health
- [x] Character window: **Body** tab (body figure with worn items and injuries; slots head, body, body second layer, legs, feet, wrist) and **Inventory** tab ([design](docs/design/inventory.md))
- [x] Inventory: sizes tiny / small / medium / large / very large; one item per hand or an armful in both hands; pockets from the jeans; dragged slot; storage on hexes (piles, the crate, the suitcase), tools moving into a hand, decay of materials ([design](docs/design/inventory.md))
- [x] Water: containers with known or unknown contents; boiling in metal containers from day one ([design](docs/design/water.md))
- [x] Actions with time costs and requirements: gather stones and tinder, build a fireplace, friction fire (chance-based, practice helps), feed the fire, boil, cook, warm up, rest, sleep, clean and bandage wounds, splint broken bones, eat, drink, drag, split stacks ([design](docs/design/actions.md))
- [x] Fire: make it, feed it (branches or firewood split from logs), it burns out (faster in rain)
- [x] The hidden sunlight fire with the glasses
- [x] Shelter v1: lean-to next to a tree or at the foot of a cliff (a log, 6 branches, 8 leaves or an aluminium sheet). Keeps rain off, gives shade, dry storage, faster rest; grass or leaf bedding; wears out, can be repaired, collapses ([design](docs/design/shelter.md))
- [x] Crash supplies: clothes with pockets, phone, watch, glasses, the crate, the pile of wet clothes and blankets, the suitcase cache, debris on the shore, the first-aid kit washing up on day 2 ([design](docs/design/crash-supplies.md))
- [x] 🔶 **Which supplies**: decided
- [x] Weather v1: only **dry** or **wet** (rain). Rain soaks things in the open and wets clothes; the sun and fire dry them
- [x] Death means game over with the cause, and Start again
- [x] X-man mode: no health at all, nothing can kill (a switch in the Body tab)
- [x] Save/load: autosave every game hour and when the app is left; continues on start; versioned format
- [ ] Debug tools in the Body tab (add conditions, give items, toggle rain): remove before release

**Done when:** you can survive (or fail) several in-game days on the island.

## M3: Discovery system, tools and food ✅
Done 2026-10-16 ([design](docs/design/discoveries.md)). Its numbers are first guesses, tuned later in the M7 balancing pass.

- [x] 🔶 **Castaway discovery tree**: a minimum set (bag, cloth strips, sharp edge, cordage, spear, stone axe, climbing loop, coconuts, shell bowl, rain catcher, sandals and foot wraps, basket, smoking fish)
- [x] Data-driven discoveries with four states: unknown, idea, theory, made. Fire, shelter, spear, axe and bag are free; the rest open on triggers (an ingredient in hand, the first rain...) (the system is shared with Part 2, the content is per mode)
- [x] Codex tab: technologies and the island's environment (added when observed), each with a real-world note ([design](docs/design/discoveries.md))
- [x] Crafting: item pop-up actions, a Make tab for recipes (no ideas there), buildings in the hex menu
- [x] Palm trees on the coast: palm leaves, coconuts (rarely fallen, or climbed with a rope loop), palm logs
- [x] Food: coconuts (opened on a stone: water, meat, shell halves, husk), crabs and shellfish gathered on the shore (they run out and come back), spear fishing (practice helps), cooking a whole batch at once. Live animals stay in M4
- [x] Smoking and drying fish
- [x] Clothes: torn into cloth strips (bandages, splint ties, foot wraps, lashing) or tied into a bundle bag worn on the shoulder
- [x] Feet: sneakers wear out; barefoot risks cuts; palm sandals and foot wraps
- [x] Carriers: bundle bag, then a palm-leaf basket ([design](docs/design/inventory.md))
- [x] Other containers on the fire: plastic bottle over embers, coconut shell, stone boiling (bamboo waits for jungle biomes in M4) ([design](docs/design/water.md))
- [x] Tools: sharp edge (stone or aluminium), stone axe; chopping and splitting need an axe. Wear only from heavy work, head and handle wear separately, dull means slower, not broken

**Done when:** you can live on island food with home-made tools, and the first discoveries open one after another, each with a codex entry.

## M4: World and dangers ✅
- [x] One designed island for Castaway, about 35 × 60 hexes (the generator stays for Part 2); its layout and special places are discussed later in M4 ([island](docs/design/island.md))
- [x] A realistic small tropical island: beach and palms, coastal scrub, grass, dry forest, the rocky hill, pandanus; reef, lagoon and tide pools; no jungle, no bamboo; the thin stream from the pool is left for the art (M6) ([island](docs/design/island.md))
- [x] Mountains: plateaus ringed by cliff hexes (impassable rock with a face towards the lower side), slopes to walk up; stones at cliffs ([design](docs/design/heights.md))
- [x] Running out and growing back: branches and leaves per hex grow back over days, stones plenty, chopped trees stay gone ([living island](docs/design/living_island.md))
- [x] Tides: two a day; low tide opens the reef and tide pools, high tide floods a strip of beach and takes things left there; caught on the reef, swim back to land ([living island](docs/design/living_island.md))
- [x] Dangers, never an instant death: reef sharks drawn by a fresh catch, stonefish on the reef (soak in hot water), sea snakes, coral cuts ([dangers](docs/design/dangers.md))
- [x] Animals: coconut crabs (night), seabirds and their eggs, reef fish, reef sharks, stonefish; lizards and fruit bats as life (moving even while paused); a few seen animals with simple behaviour; day and night rhythm; sea snakes, harmless if left alone ([living island](docs/design/living_island.md))
- [x] Wild plants: coconut, pandanus fruit, wild ginger; a poisonous plant maybe later
- [x] Storms with warning signs: damage the lean-to, put out fires without a roof, scatter and wash away things near the beach, then more things wash up ([dangers](docs/design/dangers.md))
- [x] Seasons, compressed: a game is about 20–30 game days (2–3 hours of play); it starts at the end of the dry season, the wet season comes around day 10–15; the first storm's timing is set with the story in M5 ([dangers](docs/design/dangers.md))
- [x] Moving and seeing: 4 min per step (slower into the unknown and at night), time on screen 10 game min/s for short actions, up to 60 for long ones (real-time model too, idle time at 10/s); vision by line of sight (3 hexes by day, 2 at night with light, 1 without; light from a fire, a torch, the phone), the seen island stays as a map ([island](docs/design/island.md))
- [x] Things washing up (many in the first days, after storms) and washing away (high tide, storms) ([island](docs/design/island.md))
- [x] Special places and easter eggs: the cave in the small hill (tally marks, a rusty skate blade to restore), the summit view, the bird cliffs, the overgrown WWII engine, the tide-pool cove, the driftwood beach; the hatch with its numbers, the treasure map in a bottle, the burned rum barrels ([island](docs/design/island.md))
- [x] The Dr. Stone nod on the islet: a lifelike cracked statue with a stone swallow, holding a papyrus with the recipe for a coconut telephone (two shell halves and a cord; nobody answers) ([island](docs/design/island.md))
- [x] Foraging and wild ginger tea: ginger dug up on shady hexes; the idea from drinking cold water while cold, plus seeing ginger; brewed in the Boil water category; eases an upset stomach ([island](docs/design/island.md))
- [x] Interruptible actions: critical needs, a fire too low for the work, sunset and bad injuries stop the work and ask Continue / Stop; half-done work keeps its progress; sleep until rested or sunrise; fixed sunrise 6:00 and sunset 18:30 ([design](docs/design/interruptions.md))
- [x] Fewer actions at every moment: Build window, constructions, one source per hex, Walk and double tap, hint cards, self-care from the Body tab, categories in the hex menu ([ui](docs/design/ui.md))
- [x] A main action per hex (smart: the fire cooks, boils or is fed depending on what you have; trees and palms are chopped); long press opens the full menu with Observe at the end; only actions on constructions and on hexes you can't walk onto are done from next to them, everything else standing on the hex with what is there ([ui](docs/design/ui.md))
- [x] Tap and tap again (play-test: actions on a single tap happened by accident): a tap walks towards the hex and marks it, showing its main action's icon; a tap on the marked hex does it; long press opens the full menu. On trial: to be judged in the play-test ([ui](docs/design/ui.md))
- [x] Walking only with what you know: to a seen hex, pathfinding over seen hexes only (never through the fog); into the fog, step by step by five rules (towards the goal, side steps never farther, arrived next to a blocked goal, never back, never past the goal) ([ui](docs/design/ui.md))

**Done when:** the island feels alive and dangerous, and exploring it is worth the risk.

## M5: Island content and ending
- [x] Discovery tree: 23 already; new for the endings: the pandanus sail (gathering pandanus leaves) and the raft site with its parts (mast, steering oar, roof); the bonfire upgrade and drawing in the sand are plain actions, always there and never explained
- [x] Shelter progression: a raised hut on posts, built new (full materials) or as an upgrade of a lean-to (parts reused, storage kept); storms do only light damage ([shelter](docs/design/shelter.md))
- [x] Water: already built (rain, coconuts, boiling, bottles, cans, shells); the raft counts the water loaded in days; no clay or pottery ([water](docs/design/water.md))
- [x] The tutorial (moved from M7): the first quest line, onboarding: look around, keep your water, your body, fire, tools, food, shelter; then the raft quest starts ([tutorial](docs/design/tutorial.md))
- [ ] The tutorial reworked (agreed 2026-11-25, not built): 12 steps that teach the controls first (look around, walk, the main action, take, more actions, your body and the Quests tab, yourself), then fire, make, cook, shelter; exact checklists, a highlighted hex; only on the first playthrough, "Show the tutorial again" in the settings ([tutorial](docs/design/tutorial.md))
- [x] Two endings (details below): the hidden **bold rescue** and the guided **long raft escape**
- [x] Quest system (data-driven): steps partly in order, partly in parallel, hints; the raft quest starts when the tutorial ends; a Quests tab (the character window gets tabs on their own row and an icon Close) and the current steps on the main screen ([endings](docs/design/endings.md))
- [x] Real stories in the codex, unlocked by related actions (triggers agreed, [story](docs/design/story.md)): Alexander Selkirk (4+ years, rescued by a passing ship in 1709), the Pikelot SOS rescues (2020 and 2024), Kon-Tiki (1947), Poon Lim (133 days adrift), Steven Callahan (76 days), José Salvador Alvarenga (about 14 months adrift)
- [x] The story, kept light ([story](docs/design/story.md)): no name or backstory; a black screen with a few lines at the start; the phone's messages from before the flight (a plain list of cards); an American football in the suitcase (its use decided later)
- [x] The days as tally marks on the Codex's first line (a tap: "12 days on the island"); text screens and an end screen per ending (days, a few numbers, New game); the bold rescue learned only the next morning ([endings](docs/design/endings.md))
- [x] Debug tools in debug builds: skip to day N, a storm now, turn the wind, a plane pass now, give items

### Build order (proposed 2026-11-23; steps 1–12 built 2026-11-24, waiting for the play-test)
1. Debug tools
2. The fire in three stages (fire → campfire → bonfire) and green-leaf smoke
3. The story bits: the opening black screen, the phone's messages, the football in the suitcase, the days as tally marks in the Codex
4. The character window's new look (tabs on their own row, icon Close), the quest system, the Quests tab and the steps on the main screen
5. The tutorial quest line
6. Text screens and end screens (death on the island reworked first)
7. The search plane, drawings in the sand made bolder, the bold rescue
8. The wind (the trade wind, turning offshore now and then; Observe tells it)
9. The raft: pandanus leaves and the sail, the raft site and its parts, supplies in days, the raft quest, setting sail, the reef, the voyage endings
10. The raised hut
11. The real stories in the codex
12. Balancing: full playthroughs (first check done by simulation, see [endings](docs/design/endings.md#first-check-m5-step-12-2026-11-24-what-the-numbers-add-up-to); the real tuning comes from playing)

### Ending 1: the bold rescue (hidden, quick, luck)
Agreed 2026-11-22 ([endings](docs/design/endings.md)): search days 1–5, the plane heard by day (a card); the fire in three stages (fire → campfire → bonfire), green leaves for smoke; drawings in the sand (SOS, HELP, shapes) made bolder with stones or logs trip by trip; chances by time of day.
Inspired by real rescues: chances are highest in the first days, while people are still searching.
- Possible only during a **search window** of the first few in-game days
- Needs a huge signal that costs **most or all** of the player's resources (for example a large signal fire on high ground, an SOS on the beach)
- **Chance-based**: a big enough signal makes rescue likely but never certain. If it fails, the player has burned everything they had, and the hard part begins
- **No hints at all**: not in quests, tips or the codex until the player finds it. The reward for those who think of it is finishing in a few game days
- **Only the world itself hints at it**: during the search window the player sometimes hears or sees a **search plane** far away. Nothing explains it; an attentive player may connect the dots
- 🔶 **Tuning**: window length, signal size, odds

### Ending 2: the long raft escape (guided, quest-driven)
Agreed 2026-11-22 ([endings](docs/design/endings.md)): a raft site on the shore (logs, rope, a mast, a pandanus sail, a steering oar, a required roof; the aluminium sheet as roof catches rain at sea); days of water and food; leave at high tide with an offshore wind or be thrown on the reef; the voyage told by preparation; no water: 1% rescue.
Inspired by *Cast Away* and Kon-Tiki: the raft takes you to where ships pass.
- A **quest line with hints**: what to build, which supplies are needed, when to leave
- Preparation: a raft from logs and cordage, a sail, water storage, preserved food (dried fish, coconuts)
- Waiting for the **right wind and tide** to get past the reef (failing to wait can wreck the raft in the surf)
- **No playable sea phase.** Success is decided by what the player prepared before setting sail: the raft, supplies and timing
- The voyage is told as a **short ending story** (illustrated text screens): days adrift and rescue by a passing ship. The story varies with how well the player prepared
- 🔶 **Failure**: what happens when the player sets sail badly prepared (the raft is wrecked in the surf and the player washes back ashore, or game over)
- [ ] Balancing pass for a full playthrough

**Done when:** the island can be played from start to finish.

## M6: Art and audio
- [ ] Style guide: palette, tile size, character size, directions, animation list
- [ ] AI-assisted pixel art plus manual cleanup (consistent grid and palette)
- [ ] Character animations (walk, gather, chop, craft, idle)
- [ ] UI art and icons
- [ ] Sound effects and music (free/licensed libraries)

**Done when:** no placeholder art or sound is left.

## M7: Onboarding and polish
- [ ] UX pass for one-handed portrait play
- [ ] Idea: a small mark on hexes that have more actions than the main one (long press)
- [ ] 🔶 **Hex menu type**: with categories the number of actions is fine, so this is a UI/UX choice, not a gameplay one: keep the current list, or a shortlist with More…, grouping by thing, or an icon grid ([suggestions](docs/design/ui.md)). The menu is still placed by hand next to its hex; rebuild it with a container (AnchorBox) as part of this
- [ ] Performance on low-end devices
- [ ] Settings (sound, language)
- [ ] 🔶 **Languages**
- [ ] 🔶 **Saving: local only, or cloud backup too**

**Done when:** someone who has never seen the game can play it without help.

## M8: Release
- [ ] 🔶 **Final name**
- [ ] Rewarded ads (AdMob) behind one interface, plus a "remove ads" option to consider
- [ ] UMP consent (GDPR) and a privacy policy page
- [ ] Target audience 13+ (to avoid Families policy restrictions)
- [ ] Play Console: store listing, screenshots, content rating
- [ ] Testing track. The closed-test requirement (a group of testers for 14 days) applies to personal accounts created after Nov 2023. Check whether Play Console asks for it for this app. Run an internal test either way
- [ ] Production release

**Done when:** Castaway is on Google Play.

---

# Part 2: Stone Age life

A new game mode, not a continuation of Castaway. The main character is a person born into the Stone Age on a large continent. There are other people, and over generations a tribe grows from a small band into an Iron Age settlement.

This part is planned only roughly. Each milestone gets detailed when we reach it. It builds on Part 1's systems (actions, discoveries, needs, clock, codex), so it mostly **adds** to them rather than replacing them.

**Historical spine:** small band (Paleolithic) → settled village with farming (Neolithic) → specialists and trade (Copper/Bronze) → iron working (Iron Age). Each step needs the one before it: farming creates a food surplus, the surplus feeds specialists, specialists make metal.

## M9: The big land
- [ ] Mode selection: Castaway or Stone Age life
- [ ] 🔶 **How the modes are presented**: both open from the start, or Castaway unlocks Stone Age life?
- [ ] 🔶 **Setting**: which region and period (Ice Age Europe? a river valley?). It decides the climate, animals and plants
- [ ] 🔶 **Map generation and size**: the big land almost certainly needs procedural generation
- [ ] New biomes: steppe, river valley, forest, hills, marsh, mountains; plus big game (aurochs, deer, mammoth or bison depending on the setting)
- [ ] Four seasons with real winters: cold becomes a main danger
- [ ] Warm drinks and food that warm the body in the cold. This needs water and food to have a temperature (hot, warm, cooling down)
- [ ] Sun and heat: heatstroke from hard work in the midday sun, a palm-leaf hat against it
- [ ] Stale water: water left standing for days (in a catcher, a container or a puddle) goes stale and needs boiling. A catcher made of leaves gets dirty sooner than one made of metal
- [ ] Predators (wolves, bears, big cats depending on the setting) that come closer at night
- [ ] Stone Age discovery tree, Paleolithic part: fire, knapping, hafted spear, cordage, hide clothing, cooking, traps, bone needle, bow, the dog
- [ ] Map split into chunks: only nearby chunks are simulated in detail, distant ones roughly
- [ ] Performance check on the phone with the larger map

**Done when:** the solo main character can explore and survive on the big land.

## M10: Meeting people
- [ ] Other humans in the world: wandering families and small bands
- [ ] 🔶 **How the tribe grows**: rescuing people, persuading them to join, families and children, merging with another band
- [ ] Tribe members as characters: name, age, skills, traits, needs (simpler than the main character's)
- [ ] Trust and relationships (simple: a person joins when trust is high enough)
- [ ] Shared camp and shared stockpile

**Done when:** the main character has a small group of 3–5 people following them.

## M11: The half-autonomous tribe
- [ ] Jobs and priorities: gatherer, hunter, builder, fire keeper, and more as discoveries unlock them
- [ ] A task board: members pick tasks from a shared list
- [ ] Orders on hexes: "gather here", "build here", "this is the camp area"
- [ ] Members can only do what the tribe has **discovered**: the main character discovers, the tribe repeats
- [ ] Group hunting of big game (impossible alone, possible together)
- [ ] Tribe screen designed for portrait: members, jobs, stockpile
- [ ] 🔶 **Time model with many actors**: does the action-time hybrid still feel right when the whole tribe is working? Add a "let time pass" control?

**Done when:** a tribe of about 10 keeps the camp running while the main character explores.

## M12: Generations and the heir
- [ ] Ageing, births, deaths
- [ ] **Heir mechanic**: when the main character dies, the player picks a successor from the tribe
- [ ] Skills passed on by teaching: a member learns faster next to someone skilled
- [ ] Soft knowledge loss: if nobody practises a skill for a long time, the tribe can forget it (the "Tasmania effect")
- [ ] 🔶 **How harsh should knowledge loss be?** Possibly only a slowdown, never a full loss
- [ ] Tribe chronicle: a short history of past leaders and their discoveries

**Done when:** the game survives its first leader's death and continues with the heir.

## M13: Neolithic, the settled village
- [ ] Farming: wild grain → sowing → harvesting, tied to the seasons
- [ ] Herding: goats or sheep, later cattle
- [ ] Permanent houses (wattle and daub), granaries, pottery for storage
- [ ] Weaving and textiles
- [ ] Food surplus as a visible number: it decides how many specialists the tribe can feed
- [ ] 🔶 **Nomadic or settled**: can the tribe move its camp, and does settling down cost anything?

**Done when:** the tribe lives in a village and food is no longer the daily worry.

## M14: Neighbours and trade
- [ ] Other tribes with their own territory and settlements
- [ ] Relations: friendly, neutral, hostile
- [ ] Trade: swapping goods, and later rare materials (obsidian, amber, copper, **tin**)
- [ ] Expeditions: send members on a journey to a distant hex
- [ ] 🔶 **How much conflict**: none, raids only, or fighting? This sets the tone of the game
- [ ] Possibly learning discoveries from neighbours (culture spreads)

**Done when:** the tribe has neighbours it trades with or fears.

## M15: Metals
- [ ] Copper: native copper, charcoal kiln, smelting, casting in moulds
- [ ] Specialists: the smith role, fed by the surplus
- [ ] Bronze: copper plus tin, and tin only comes from trade or a far expedition
- [ ] Iron: charcoal on a large scale, bloomery furnace, bellows, forging the bloom
- [ ] Codex entries for all metal steps
- [ ] 🔶 **The ending**: what reaching the Iron Age means. An epilogue? Sandbox mode afterwards? A score from the chronicle?

**Done when:** the tribe can make iron tools, and the game has an ending.

## M16: Stone Age life release
- [ ] Balancing a long game (dozens of hours, several generations)
- [ ] Performance and save size with many characters
- [ ] Tutorial for tribe management
- [ ] Castaway saves still load correctly after the update
- [ ] Release as an update

**Done when:** Stone Age life is on Google Play.

---

## Ideas parking lot
Not planned, just kept so they don't get lost.
- Steampunk era as a far-future expansion
- Random events: storms, migrations, disease, visitors
- Achievements
- Cave paintings as a way to record the tribe's chronicle
- Seasonal festivals and rituals
- Skills shown as progress (practice); likely needed in Stone Age life
- Historical entries in the codex
- Solar disinfection of water (a clear bottle in the sun), see [water design](docs/design/water.md)
