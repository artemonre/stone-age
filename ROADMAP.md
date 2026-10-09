# Roadmap

The target is the **island MVP**: solo survival from the Paleolithic to about copper, ending with leaving the island. See [docs/game-concept.md](docs/game-concept.md) for the decisions behind it.

The roadmap is milestone-based and has no dates. Each milestone ends with a playable build on a real phone. 🔶 marks a **decision point**: something we discuss and decide before or during that milestone.

## Principles

- **One game clock.** No system reads real-world time directly, so the time model can be changed by swapping what moves the clock forward.
- **Data-driven content.** Items, actions, discoveries and codex entries live in data files, not in code.
- **Separate the world from the HUD.** That keeps portrait/landscape a layout change, not a rewrite.
- **Offline first.** The game works without a network. Ads are an optional bonus that fails quietly.
- **Placeholder art first.** Gameplay never waits for final art.
- **Pixel-perfect rendering.** Nearest-neighbour filtering and integer scaling and zoom.
- **Save compatibility.** Save files carry a version number from the first save onward.

---

## M0: Foundation
- [ ] Git repository and GitHub remote
- [ ] Godot 4 project with a portrait, pixel-perfect viewport setup
- [ ] Android export working: an empty project runs on a real phone
- [ ] Folder structure for scenes, scripts, data and art
- [ ] A first placeholder tile and character (taken from the concept mockups)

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
- [ ] Closed testing (new personal Play accounts need a closed test with testers before production; check the current requirement)
- [ ] Production release

**Done when:** the island MVP is on Google Play.

---

## After the MVP (rough order)
1. The big land: a larger map and new biomes
2. Tribe: half-autonomous members, a job and priority system
3. Heir mechanic
4. Neolithic: farming, herding, permanent houses, weaving
5. Copper → bronze (tin and trade) → iron (bloomery, bellows, forging)
6. Other tribes and trade
7. Ideas parking lot: steampunk era, events, achievements
