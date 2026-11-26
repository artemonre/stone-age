# The tutorial (M5)

Status: **rework built 2026-11-25** (agreed the same day); the steps are data in
`data/quests.json`. It replaced the first version (M5 step 5, 2026-11-23). Moved from M7 into M5 on
2026-11-22.

The first quest line, on the quest system ([endings](endings.md#quests)). It is onboarding: it
teaches how to **control and read the game** first, then the first survival basics. Every step
says **exactly what to do**. It never mentions signals or the plane (the bold rescue stays hidden).

## How a step looks

- **Name** and **text**: what to do, plainly, in **about two lines** on a small phone (long
  explanations go into the extra text).
- **Extra text**: an example or the reason ("For example, …"). Only in the Quests tab.
- **Checklist**: the exact actions as parts (✓/○), when a step has more than one.
- **On the main screen** (added 2026-11-26), under the bars on a light paper strip: the first
  open step's name, text and checklist, and "+N more" when other steps are open too. A tap opens
  the Quests tab. On a crowded small screen the strip gets only the room left and scrolls. The
  hex, FPS and version line moved up next to the clock (errors still show in red under the bars).
- **Highlight**: the hex the step is about gets a **pulsing ring**, with a small **arrow at the
  screen's edge** when it is off-screen. The step names its target in the data ("the crate", "a
  beach hex with crabs"); the game picks the actual hex.
- No step asks to **waste** anything (no drinking or eating just to tick a box): a step is done
  by learning the action, not by using up supplies.
- Time keeps running when a step opens (as now). **To think about later**: a card that pauses
  the time until it is read.

## Steps

1. **Look around**
   "Drag the map to look around. Pinch to zoom in and out."
   Extra: "Somewhere here, things from the plane washed up."
   ○ drag the map ○ zoom in or out. No highlight.
2. **Walk**
   "Tap a hex once and you walk towards it."
   Highlight: a hex 3–4 steps away. Done: you arrive there.
3. **The main action**
   "Many hexes have a main action. The first tap shows it, the second tap does it."
   Highlight: the crate.
   Extra: "The crate's main action is to look inside. Try it and see what survived the crash."
   Done: the crate is opened.
4. **Take what's useful**
   "Tap an item to see what you can do with it. Take a water bottle and the snacks."
   Done: you hold water.
5. **More actions**
   "Every hex has more actions. Press and hold to see them all."
   Highlight: a beach hex where crabs live.
   Extra: "For example, observe a beach hex: there may be small crabs to eat."
   ○ open the full menu ○ Observe.
6. **Your body**
   "Your needs are at the top of the screen. Tap them, or the Character button below, for the
   details."
   Extra: "The blue bar is thirst. Not enough water kills faster than almost anything. Drink to
   fill it, and the same with food and hunger. The crate's supplies won't last."
   "Your current tasks are shown under the bars. The Quests tab has the details and the hints
   for each." (A tap on the task line opens it too; both ways count.)
   ○ open the character window ○ open the Quests tab.
7. **You yourself**
   "Tap your character for actions on yourself: rest, sleep, gather what's underfoot."
   Extra: "Everything takes time and strength. Rest when the purple bar runs low."
   ○ tap yourself ○ rest a little.
8. **Fire: gather**
   "Fire comes first: it's the most important thing you can have here. It warms, gives light,
   cooks food and makes water safe. It needs no tools, just dry tinder and branches."
   Highlight: dry grass, then a tree.
   ○ tinder from dry grass ○ 2 branches from under a tree.
9. **Fire: build and light**
   "Things you build are in the Build window (bottom right)."
   ○ Build → Fire, place it ○ light it ○ feed it.
10. **Make**
    "The Make tab shows what you can make from what you know and carry. What you learn goes
    into the Codex."
    Extra: "Strike a stone with another stone: the flake that breaks off is sharp. Stones lie on
    rocky ground."
    ○ get 2 stones ○ make a sharp stone.
11. **Cook**
    "A lit fire's main action is smart: it cooks if you carry raw food, boils water if you carry
    some."
    ○ catch crabs or fish ○ cook them on the fire. Done when the food is cooked (eat it when
    hungry).
12. **Shelter**
    As before: ○ a stone axe ○ a log ○ the lean-to, each with an exact hint ("chop a tree: its
    main action, with the axe in hand").

Texts are drafts, to be polished. The step texts in `data/quests.json` were shortened to about
two lines on 2026-11-26 (the reasons moved into the extra text), and the raft quest's texts became
plain instructions too, as they show on the main screen.

## Only on the first playthrough

- A **"tutorial seen"** flag in the app's own preferences (`user://prefs.cfg`), apart from the
  saved game: New game doesn't reset it, so later games start without the tutorial. It is set
  when the tutorial is **finished** (a game lost halfway shows it again).
- **Show the tutorial again**: a button in the settings (shown once the tutorial has been seen)
  that clears the flag, for the next new game.
- **Open**: when the raft quest starts in a game without the tutorial (it starts when the
  tutorial ends). Options: at once after the opening lines; after the first lean-to; the morning
  of day 2. To be decided while play-testing. **For now it starts at once.**
