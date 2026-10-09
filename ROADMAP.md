# Roadmap

The game has two chapters:
- **Chapter 1: The island (MVP).** Solo survival from the Paleolithic to about copper, ending with leaving the island. Released first.
- **Chapter 2: The big land.** Tribes, generations, farming, neighbours and metals, up to the Iron Age. Released as an update to the same game.

See [docs/game-concept.md](docs/game-concept.md) for the decisions behind it.

The roadmap is milestone-based and has no dates. Each milestone ends with a playable build on a real phone. 🔶 marks a **decision point**: something we discuss and decide before or during that milestone.

## Principles

- **One game clock.** No system reads real-world time directly, so the time model can be changed by swapping what moves the clock forward.
- **Data-driven content.** Items, actions, discoveries and codex entries live in data files, not in code.
- **Separate the world from the HUD.** That keeps portrait/landscape a layout change, not a rewrite.
- **Offline first.** The game works without a network. Ads are an optional bonus that fails quietly.
- **Placeholder art first.** Gameplay never waits for final art.
- **Pixel-perfect rendering.** Nearest-neighbour filtering and integer scaling and zoom.
- **Save compatibility.** Save files carry a version number from the first save onward.
- **Characters, not "the player".** Every action is performed by a character. The main character is just the one controlled by taps. Chapter 2's tribe members then reuse the same actions through AI instead of new code.
- **Simulation that scales.** Chapter 1 has one character and a small map, but systems should not assume that. Many actors, a bigger map and parts of the world simulated off screen come in Chapter 2.

---

## M0: Foundation
- [x] Git repository and GitHub remote
- [x] Godot 4 project with a portrait, pixel-perfect viewport setup
- [x] Android export working: an empty project runs on a real phone
- [x] Folder structure for scenes, scripts, data and art
- [x] A first placeholder tile and character (taken from the concept mockups)

**Done when:** a blank Godot app built from the repo runs on the phone.

## M1: Hex prototype and time model
- [ ] Squashed flat-top hex map rendered from data
- [ ] Camera: drag to pan, zoom in integer steps
- [ ] Tap a hex to walk there, with pathfinding around blocked hexes
- [ ] Game clock plus the action-time model: walking costs time, and the world advances only during actions
- [ ] Two test actions: gather wood, drink water
- [ ] Simple day/night tint driven by the clock
- [ ] Debug overlay: clock, hex coordinates, FPS
- [ ] 🔶 **Time model experiment**: try hybrid vs real-time with pause for a few days on the phone, then confirm
- [ ] 🔶 **Survival needs**: choose the set (candidates: warmth, water, food, rest)

**Done when:** you can walk around a hex island, act, and watch day turn into night.

## M2: Survival core
- [ ] The chosen survival needs, with UI
- [ ] Inventory and resources
- [ ] Actions with time costs and requirements (tools, nearby fire, terrain)
- [ ] Interruptible actions (an event stops a long action)
- [ ] Fire: make it, feed it, it burns out
- [ ] Shelter v1 (lean-to)
- [ ] Weather and seasons v1 (temperature affects warmth)
- [ ] Death means the trial is failed, with a restart flow
- [ ] Save/load: autosave, versioned format

**Done when:** you can survive (or fail) several in-game days on the island.

## M3: Discovery system and codex
- [ ] 🔶 **Tech/discovery tree for the island** (Paleolithic → about copper), drafted together in a document first
- [ ] Data-driven discovery tree: prerequisites, unlocks
- [ ] How discoveries happen (experimenting, observation, combining items)
- [ ] Codex screen with real-world entries
- [ ] Crafting and building UI

**Done when:** the first five or six discoveries can be made in sequence, each with a codex entry.

## M4: World and dangers
- [ ] 🔶 **Handmade or procedural island, and its size**
- [ ] Biomes and terrain on hexes (forest, beach, rocks, river, clay)
- [ ] Resource regrowth and depletion
- [ ] 🔶 **Hunting and danger on hexes**
- [ ] Animals: prey and predators with simple AI that runs on the game clock
- [ ] Predators come closer at night, and seasonal effects (frozen water in winter)
- [ ] Fog of war and exploration

**Done when:** the island feels alive and dangerous, and exploring it is worth the risk.

## M5: Island content and ending
- [ ] Full island discovery tree (about 15–20 milestones)
- [ ] Dog companion (optional, but historically fitting before farming)
- [ ] Shelter progression (lean-to → hut)
- [ ] Pottery, and copper as the island ceiling
- [ ] Ending: build a raft and leave the island ("the trial is passed")
- [ ] 🔶 **Story or lore vs pure sandbox**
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
- [ ] 🔶 **Tutorial approach** (the island start itself as a guided tutorial?)
- [ ] UX pass for one-handed portrait play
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

**Done when:** the island MVP is on Google Play.

---

# Chapter 2: The big land

The raft lands on a large continent. The main character is no longer alone: there are other people, and over generations a tribe grows from a few survivors into an Iron Age settlement.

This chapter is planned only roughly. Each milestone gets detailed when we reach it. Chapter 2 builds on Chapter 1's systems (actions, discoveries, needs, clock, codex), so it mostly **adds** to them rather than replacing them.

**Historical spine:** small band (Paleolithic) → settled village with farming (Neolithic) → specialists and trade (Copper/Bronze) → iron working (Iron Age). Each step needs the one before it: farming creates a food surplus, the surplus feeds specialists, specialists make metal.

## M9: Arrival on the big land
- [ ] 🔶 **How Chapter 1 carries over**: the same save continuing, or a new start? What is kept (discoveries, the dog, items on the raft)?
- [ ] 🔶 **Map generation and size**: the big land almost certainly needs procedural generation
- [ ] New biomes: steppe, river valley, hills, marsh, mountains; plus big game (aurochs, deer, mammoth or bison depending on the setting)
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

## M16: Chapter 2 release
- [ ] Balancing a long game (dozens of hours, several generations)
- [ ] Performance and save size with many characters
- [ ] Tutorial for tribe management
- [ ] Older saves load correctly after the update
- [ ] Release as an update

**Done when:** Chapter 2 is on Google Play.

---

## Ideas parking lot
Not planned, just kept so they don't get lost.
- Steampunk era as a far-future expansion
- Random events: storms, migrations, disease, visitors
- Achievements
- Cave paintings as a way to record the tribe's chronicle
- Seasonal festivals and rituals
