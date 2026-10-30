# UI, menus and layouts

Status: **M4.** Steps 1 to 4 (below) are built; step 4 changed how taps work (step 3's tap and the double tap of step 1 are replaced). With them the number of actions per hex is fine, so the choice of menu type is a UI/UX question, postponed to M7 (ROADMAP).

The HUD works, but it was built one piece at a time while the systems grew. Before M4 adds
more actions, it needs a proper pass on menus and layouts as a whole.

## Step 1: fewer actions at every moment (M4, built 2026-10-19)

Before choosing a new menu, cut what each menu has to show. The menu itself stays as it is
for now.

### Build window

- A small icon button above **Make** opens the **Build** window: every construction (anything
  built on a hex), as a grid of square buttons: icon, a one-line name, and two numbers in the top
  corners: resources (left) and conditions (right) as met/all, e.g. 1/2. Nothing shows when
  there are none. Only buildings the character knows appear (as in Make).
- Tapping one opens its card: a bigger icon, the name, a short description, the resources and
  the conditions (green when met right now, red when not), and **Build** / **Close**.
- **Build** switches to placing: the rest of the interface hides; the map stays still (no panning
  or zooming; it stays where it was, at the default zoom). Resources and conditions are at the
  top of the screen; at the bottom the name and full description, with **Build** and **Cancel**
  above them. A see-through blueprint of the building stands on the character's hex, green when
  it can be built there and red when it can't. Tapping any hex moves it there. **Build** is active
  only when everything is met; the character then walks to that hex and builds it.
- Building, the character stands on the construction's hex, but takes materials from the hexes
  around it too (only for constructing).
- Conditions: nothing else stands on the hex; dry, open land; the character can get there; the
  lean-to also needs a tree or the foot of a cliff next to it. A pile on the chosen hex is no
  problem: it is moved to the land next to it.

### Constructions

- The fireplace, the lean-to and the rain catcher are **constructions**. You can walk through
  them. While someone stands on one without being inside it (sleeping or resting in the lean-to),
  it is drawn see-through. Inside it, the character disappears and the construction is solid
  (the bubble with what they are doing stays).
- It is used from its own hex or any hex next to it.
- Nothing lies on a construction's hex: anything put down there goes into its storage if it has
  one (the lean-to), otherwise onto the land next to it, as in the water. Nothing is gathered
  there either (no stones or tinder underfoot, no crabs).

### One main source per hex

Every hex has one main thing to do something with, sometimes one extra:

- a construction, a tree, a palm, a rock, the crate or suitcase, water, a spring...;
- the extra is a pile next to a palm or a rock, crabs under a palm, or someone standing there.
- Shallow water has one kind of catch: shellfish by rocky shores, otherwise fish or small fish.
  Drinking or filling from the sea is offered only on deep water for now.
- Gathering stones or tinder underfoot is offered on the character's own hex, except on a
  construction.

### Walk

- A hex that can be walked onto has a big **Walk** button at the top of its menu, always in the
  same place. Not on the character's own hex.
- ~~A double tap walks anywhere; a single tap on a hex with a menu opens it 0.15 s later.~~
  Replaced by step 4: a single tap walks anywhere, with no delay.

### Actions that can't be done yet

- An action button shows only its name, plus the two corner numbers (resources and
  conditions, met/all). An inactive one is dimmed; tapping it opens a small card with what it
  needs, green and red. The same goes for item actions in the inventory pop-up and the
  care actions in the Body tab.

### Self-care from the character window

- Tapping a condition in the Body tab shows what helps: Clean and Bandage for a wound, Splint for
  a fracture, Eat when hungry, Drink when thirsty. They are no longer in the hex menu.
- **Eat** and **Drink** pick the best thing to hand (carried, or kept on the character's own hex,
  including a rain catcher standing there): the safest first (no raw-food risk, no unboiled
  water if there is something better; never sea water); then what fills the most without
  overfilling (if everything overfills, the smallest); then what spoils soonest.
- Eating and drinking a chosen item from the inventory stays as it is. Rest and sleep stay in the
  hex menu for now.

## Step 2: categories in the hex menu (M4, built 2026-10-19)

- Actions that belong together are one **category** button that opens them as a second level of
  the same menu (title, the options, **Back**). Options keep everything actions have: corner
  numbers, dimmed with a hint card, × for doing several times, and what is at hand
  ("Branches (4)"). A category with only one of its actions offered shows that action as a plain
  button. Categories are data: `data/menus.json`; an action's `option` is its name inside one.
- Lit fire: **Feed the fire** (Branches, Firewood) · **Cook** (one option per kind of raw food at
  hand, e.g. Fish (2); Smoke fish) · **Boil water** (On the fire, With hot stones). Unlit: Light a
  fire. **Warm up** is gone: a lit fire next to you warms you and dries your clothes anyway.
- Lean-to: **Open** · **Look after** (Repair, Grass bedding, Leaf bedding). Own hex: **Rest**
  (Rest, Sleep) and gathering underfoot. Palm: **Gather** (Leaves, Coconuts) · Chop down.
- A pile is one button, **Pile**, opening it in the storage view, which has **Pick up all**;
  splitting a log is an item action on the logs there.
- Observe moves to the long-press menu (step 3).

## Step 3: one tap does the main action (M4, built 2026-10-22)

- (Replaced by step 4: a tap now walks and marks the hex, a second tap does the main action.
  The main actions below stay.)
- **One tap** on a hex does its **main action**; a **long press** opens the full menu (the main
  action too, everything else, and **Observe** at the end). A plain hex: a tap walks, as now. The
  character's own hex has no single main action: a tap opens the menu. Double tap still walks
  anywhere; the short wait before a tap acts stays.
- Main actions, **smart** where it helps:

  | Hex | Main action |
  |---|---|
  | Tree, palm | Chop down (what players expect; gathering branches, leaves, coconuts: long press) |
  | Lit fire | Cook if there is raw food at hand; else Boil if there is water to boil; else Feed the fire |
  | Unlit fireplace | Light the fire |
  | Rock, cliff | Gather stones |
  | Shallow water | none: walking there (its catch is in the long-press menu) |
  | Spring, rain catcher | Drink |
  | Pile, crate, suitcase, lean-to | Open |

- Only what is plainly there is a main action (a tree, stones, the pool, a pile, a fire...). Small
  things on a hex (crabs, fish, shellfish, ginger, coconut crabs, eggs) are extra actions in the
  long-press menu: a tap on such a hex just walks onto it (or opens the menu if it can't be walked
  onto).
- A main action that can't be done: a thought bubble with the problem over the character, and a
  message in the log (e.g. no axe). Nothing else happens.
- **Where actions are done from**: only actions on constructions and on hexes that can't be walked
  onto (a tree, a cliff, deep water, the spring) can be done from a hex next to them. Everything else
  (gathering stones, spearing fish, catching crabs…) is done standing on the hex itself, and uses
  only what is carried and what lies on the hex where the character stands (taking from the hexes
  around is only for building).
- Learning it: good onboarding later (M7). An idea for then: a small mark on hexes that have more
  than the main action.

## Step 4: tap, then tap again (M4, built 2026-10-25, on trial)

Play-testing step 3 showed actions happening by accident: a tap meant to walk or look chopped a
tree or lit a fire. A tap must be cheap and safe.

- **Tap** a hex: the character walks towards it (onto it, or as close as possible to a hex that
  can't be walked onto) and the hex is **marked**. A marked hex in sight that has a main action
  shows its icon in a thought bubble over it.
- **Tap the marked hex again**, at any time (while walking, after arriving, already standing on
  it), and it does that main action. Two quick taps are the same thing. **The icon decides**: a
  tap on a hex showing the icon does the action; there is no hidden state about arriving. Repeating
  work (another fish) is one more tap.
- The mark stays until another hex is tapped. The marker shows while there is an icon, while the
  character is busy, or while the hex's menu is open. The icon follows the situation (the fire's
  smart action changes as food or water comes to hand). Hexes out of sight have no icon: nothing is
  known for sure about them.
- **The character's own hex**: a tap marks it if it has a main action (standing on a pile, in
  the shallows); with none, a tap opens the character menu (rest, sleep, gathering underfoot).
  When the own hex has a main action, the character menu is under the long press.
- **Long press** anywhere opens the full menu, Observe at the end, as before (it marks the hex too).
  On a hex out of sight it only says what the hex is (as last seen, without what can only be
  seen right now, like a fire's hours left) and offers **Walk** (as close as possible): no actions.
- Gone: the double tap to walk and the 0.15 s wait before a tap acts.
- To judge in the play-test. Alternatives discussed: a virtual stick (Stardew Valley offers one
  on mobile; it doesn't fit steps on hexes that cost game minutes), a strict double tap (timing is
  hard with one hand and forces a wait before every tap).

## Step 5: walking where you know, and into the unknown (M4, agreed 2026-10-30, not built)

Walking used the real map, fog included: a tap far away found the best way through hexes never
seen (it found the way up the mountain on its own). Now walking uses only what the character knows.

- **A goal you have seen** (in sight or remembered): the usual pathfinding, but only over hexes
  you have seen, as you last saw them. Never through the fog. If you know no way there, the
  character doesn't move and the log says "You don't know a way there."
- **A goal in the fog** (unexplored): no pathfinding. Each step is chosen with what is in sight
  then, by five rules (tried in an interactive playground, see the chat of 2026-10-30):
  1. Only the 3 hexes **towards the goal**: the next hex on the straight line to it (worked out
     again from where the character stands, so "straight" turns as they go), and the two next
     to it (forward-left, forward-right).
  2. Straight first. A **side step** is fine if it doesn't take the character **farther** from the
     goal (closer or the same distance); between two equal ones, the one nearer the line from
     where the walk started to the goal.
  3. If the goal is **next to** the character and can't be walked onto (a tree, a cliff, the
     sea): **arrived**, stop at once (as close as it gets).
  4. Never step back onto a hex already **walked on this trip**.
  5. Never step **past the goal**, seen from where the walk started (a hex level with the goal,
     within half a hex, isn't past it).
  When no step is allowed, the character stops and the log says "The way is blocked." Steps into
  the unknown keep their 6 minutes.
- Walk in the long-press menu (also on hexes out of sight) follows the same rules.
- So the way up the mountain has to be found by exploring (the long way starts on the north shore).

## Known problems

- **The hex menu overflowed** (before steps 1 and 2): some hexes offered so many actions that the
  list ran off the screen. Fewer actions per hex and categories fixed that for now; keep an eye on
  it as M4 adds animals, tides and more resources.
- **Scrolling is not the answer.** A list of actions you have to scroll hides the right one,
  and it's slow with one hand.

## Suggestions for the hex menu (postponed to M7)

These can be combined. My recommendation is to start with the first and add the second if
the first isn't enough.

1. **Fewer, smarter buttons.** Show only the 3–4 most likely actions, plus a "More…" button
   that opens the rest. The likely ones are chosen by:
   - what's in the hands (a spear near water: Fish first; branches near a fire: Add to fire);
   - what was done on this hex last time (repeating work is the common case);
   - the situation (thirsty: Drink; dark: actions at the fire).
   Most taps then need one screen. The risk: if the guess is wrong, the player has to learn
   to look under "More…".
2. **Group by what's on the hex.** One row per thing: Fire, Palm, Pile, Water. Tapping a row
   opens its actions. The groups are short and always in the same place, so they're easy to learn.
   Piles and storages could skip the action list and open the storage view directly. That's
   where taking and putting things already lives.
3. **Icon grid.** A bottom sheet of icon tiles with short labels, 3–4 per row, instead of
   full-width text buttons. It fits 3–4 times more actions on a screen. It needs an icon for
   every action. Simple placeholders are enough at first, and the real art comes in M6.

## Other things to look at in the same pass

- Smooth scrolling (fling) on the Character and Inventory screens. It was left out on purpose for now.
- Check every layout with `tools/check_layout.sh` across screen sizes and text scales.
