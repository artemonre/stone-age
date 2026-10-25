# Inventory and carrying

Status: **designed**, numbers to be set while balancing.

## Real-world background

Before sewing, Stone Age people carried little and owned little: everything had to be carried at every camp move.

- **Natural containers that need no sewing**: animal stomachs, bladders and skins tied off as water bags; ostrich eggshell flasks (southern Africa, about 60,000 years ago); gourds (among the first domesticated plants, about 10,000 years ago); shells, coconut shells, bamboo sections; bark trays and buckets; large leaves as wraps.
- **Cordage before sewing**: a fragment of Neanderthal twisted fibre string (Abri du Maras, France) is roughly 40,000–50,000 years old. With string come bundles (a hide wrapped and tied), **knotted net bags** (still used in New Guinea, the *bilum*) and the **tumpline** (a strap over the forehead for loads on the back).
- **Sewing** came later: eyed bone needles from about 40,000–50,000 years ago; before that, holes punched with an awl and laced.
- **Bigger loads**: dragging (sledges, later the dog-pulled travois) and pack frames. Ötzi (about 5,300 years ago) had a pack frame, a belt pouch and birch-bark containers.
- **Caches**: people stored food and tools at places instead of carrying them.

## Decided

- **Slots by size, not weight:**

  | Size | Examples | Carried |
  |---|---|---|
  | **Tiny** | tinder, snacks, phone, watch, glasses (later nails) | A stack in **one hand** or a **pocket** |
  | **Small** | cans, the first-aid kit | **One per hand**, or a stack as an **armful in both hands**; also **one per pocket** (no stacking) |
  | **Medium** | water bottles, fish, branches, firewood, clothes, blankets, fireplace stones | One per hand or an armful; **not in pockets** |
  | **Large** | aluminium sheet | **One at a time, in both hands** |
  | **Very large** | a log, the suitcase | **Dragged**, one at a time |

  Big things stack only **on the ground** (a heap of rocks, a pile of boards) or in storage, later on a cart.
- **The castaway starts with hands and pockets only.** No bag in the crash supplies (detail, may change). Modern clothes have pockets: a few small-item slots.
- **Carriers are discoveries.** Several techs in the tree unlock bags and containers, each adding slots. Castaway examples: leaf bundle, woven palm-frond basket, net bag. Stone Age life adds sewn bags, pack frames and sledges.
- **Weight only for big loads.** Without a pack frame or a sledge, a person can't move something too heavy. Weight matters for those carriers, not for everyday slots.
- **Liquids always need a container.**
- **Things stay where they are made.** A chopped tree becomes a **pile of logs on its hex**; the character carries them from there.
- **Storage in the world.** Items can be dropped on the ground or stored in a cache or shelter. **Tapping the character** opens the action menu too (drop, store, eat, drink) and the character window.
- **Crafting uses everything at hand**: all of the character's slots (hands, pockets, bags) plus what lies or is stored on the character's **own hex** and on the **hex the action is done to**. Not the other hexes around.
- **Putting things down on a hex with storage** (the lean-to, the crate, the suitcase) puts them **inside** it; only what doesn't fit lands on the ground beside it.
- **Containers** in a stack: filling and boiling handle all of them; drinking or cleaning a wound uses one, and the others keep their water.
- **Using things straight from storage**: items in the crate, the suitcase or a pile can be eaten, drunk or put on directly; they are taken into the hands first. Tools for an action (an empty can, a container of water) are also taken from storage within reach.
- **Taking into busy hands**: whatever the hands hold moves to the pockets (or a bag) if there is room; if not, nothing changes and the player is told there is no room. Taking something to **drag** while already dragging lets the old thing go on the ground (the suitcase stands up again as a cache).
- **Stacking**: small things stack within a slot. Numbers are decided while balancing.
- **Tools equip themselves.** A tool doesn't need to be held to *start* an action. When the action starts, the tool moves into a hand. Whatever was in that hand goes to the bag, or is dropped on the hex if there is no room. The tool stays in hand afterwards.
- **Containers have contents, known or unknown.** A bottle holds *fresh water*, *seawater*, *boiled water*... and the player doesn't always know what's in it (water from an unknown source might be unsafe). Linked to sickness; see [water](water.md) for how containers stand heat and how water is made safe.
- **Everything wears out**: tools, crash supplies, and structures too. Structures can be repaired.
- **Food spoils.** Fresh food rots; preserved food (dried, smoked) keeps. There's no meter: the description changes on the way ("Doesn't smell quite fresh." at half its keeping time, "Has a weird smell." at 75%, "Looks bad: it's about to go off." at 90%), then it's gone. Eating food that's going off does no harm yet.
- **Dragging big things.** A big log can't be carried, only dragged: both hands are busy while moving (and walking is slower), free while standing still. The dragged item can be released onto the hex at any time. Pack frames and sledges later make heavy loads easier.

### Items left in the world

Keeping piles is cheap: a pile is a small data entry, and only visible piles are drawn. So items don't vanish for technical reasons (an arbitrary "despawn after N minutes far away" feels unfair in a persistent world). They **decay by realistic rules**:

- **By material**: leaves in days, branches and fresh food in weeks, logs slowly, stone and metal never. Small leftovers tidy themselves up this way.
- **Protection slows decay**: a cache or the shelter keeps things much longer. That's what makes building storage worth it.
- **By place**: the terrain sets the risks. The tide takes things left on the beach, rain soaks things in the open, damp ground rots things faster.
- **By wildlife nearby**: open food piles are raided by the animals living around that hex (crabs on the beach, birds, wild pigs in the jungle), so food can vanish long before it would rot.
- **Calculated lazily**: a pile stores when it was dropped and how fast it decays. Nothing is simulated between visits; the remaining amount is calculated when the hex is seen or reached.
- **One pile per hex** (holding several stacks) keeps the map and the UI tidy.
- **How a pile looks**: one big thing shows as that thing; two or more of the same big thing as a pile of three; different big things as a big heap; only smaller things as a small heap; big and smaller things together as the big look with a small heap next to it.

### Wetness

Things that can get wet have three levels: **dry → damp → soaked**.

| Where | What happens |
|---|---|
| In the rain (on the ground, in hands, worn outside a shelter) | Damp after 30 min, soaked 2 h later |
| Next to a burning fire | One level drier every 30 min |
| In the sun (daytime, no rain) | One level drier every 1.5 h |
| Open air without sun (night, or shade in a lean-to), no rain | One level drier every 3 h |
| Inside a lean-to while it rains | One level drier every 4 h |
| Crate, suitcase, pockets | Nothing changes |

- The item name shows the progress: *Blanket (soaked · dry in ~3 h)*, *Branches (damp · getting wet)*. Wet items are tinted blue in the window, stronger when soaked.
- A **burning fire** takes **damp** wood (burning 70% as long) but not soaked wood. **Lighting** a fire and **bedding** need dry materials.
- Wet clothes cool the body; for now damp and soaked cool the same.

### How much storage holds

Space is counted in **cells**, like the inventory: one cell holds one **stack**, up to the item's stack size (stacked things take less room, as in real life). **Big things** (large and very large) get few cells, **small and medium** things more, **tiny** things are never limited. A pile on the ground takes anything.

| Storage | Big cells | Small + medium cells | Tiny |
|---|---|---|---|
| Crate | 1 | 12 | any |
| Suitcase | none | 10 | any |
| Lean-to | 4 | 20 | any |

Opening a storage or a pile opens the **storage window**: its own window (title, Close; no tabs). The storage's cells at the top, **Put all** and **Take all** in the middle, and what the character carries below, just the cells (only the hands named); the storage and the inventory are each in an outlined frame that stays still, sharing the height, and what is inside a frame scrolls if longer. The inventory window shows storage as cells, like the inventory: a row of big cells, a grid of small and medium cells (one stack per cell, free cells empty), and an endless row for tiny things (one cell per stack, always one empty cell at the end). The window takes the lower two thirds of the screen.

### Character window

Opened by tapping the character. Two tabs: **Body** and **Inventory**.

#### Body tab

A **body figure** showing worn items **and injuries in the same place**: a broken arm shows on the arm, a cut on the leg. Below it, the conditions in detail (severity, cause, what helps) and health ([health](health.md)).

Worn slots:

| Slot | Examples |
|---|---|
| **Head** | Glasses *or* a hat, later a helmet |
| **Body** | Shirt |
| **Body, second layer** | Life vest; later a jacket, a blanket worn as a cloak |
| **Legs** | Jeans |
| **Feet** | Sneakers |
| **Wrist** | Watch (one wrist slot for now) |

- Tap a worn item: *Take off*, see its **wear** and whether it is **wet**. Tap an item in the inventory: *Put on*.
- **Clothes give slots**: the jeans provide the pockets. Taking them off removes the pocket row; its contents go to the hands or onto the ground.
- **Wet clothes** cool the body: welcome at noon, dangerous at night. They dry in the sun or by a fire.
- **The watch**: while worn and working, the HUD shows the exact time. Without it, only *morning / noon / evening / night*, from the sun.

#### Inventory tab

One row per kind of slot:

| Row | Slots |
|---|---|
| **Hands** | 2 |
| **Pockets** | a few, if the clothes have pockets |
| **Bag** | depends on the bag's size; hidden without a bag |
| **Dragged** | 1, any size; only once dragging is possible |

## Open questions

1. **Stack sizes and slot counts**: decided while balancing.
2. **Decay rates** per material and per storage type: decided while balancing.
3. **How the player learns what's in a container**: see [water](water.md).
4. **Repairing structures**: what it costs and how often it's needed.

## Splitting stacks

Tap a stack of two or more → **Split**: "Split <item>", the first part, a − count + counter, the second part, then Split / Cancel. The second part goes beside the first: an empty slot in the same row (an armful of two becomes one item in each hand), or a free cell in the storage (any amount on the ground). Disabled when there is no room.

## Taking, putting and moving things

- **Take**, **Put inside** and **Drop** on a stack of more than one ask how many first: a counter (− count +, All) starting at all, then OK.
- **Put away** moves a tiny or small thing from the hands into pockets or the bag; **Hold** takes a thing from a pocket or the bag into a hand: a free one, or swapping with what a hand holds if that fits where the other came from (otherwise the hand's thing is put away, or on the ground).
- **Drag and drop**: press an item a moment, then drag it; it floats in a frame above the finger. A quick swipe scrolls the window anywhere, over cells and buttons too. Onto a hand, pocket or bag slot it moves there: onto the same kind of thing as much as fits, into an empty slot, or swapping places if both fit. From storage, a slot takes what it can hold (one small thing in a pocket, an armful in the hands). Onto a storage or the ground it is put there. "It doesn't fit there." otherwise.
- **Eating and drinking from storage at hand** (the crate, a pile, the lean-to) happens right there, whatever the hands hold: the bottle stays in the crate, empty; an empty can goes back where the full one was.
- Sharp stones and aluminium shards are small: one fits in a pocket.

## Screen buttons

The bottom bar has **Character**, **Inventory** and **Make**, each opening its tab of the character window (switching from another tab), or closing the window when its tab is the one open; the Build button works the same way. The character window sits between the health bar and the message line (covering the need bars for now). Messages are a log just above the bottom bar: the last three always stay on screen, newest at the bottom, each new one pushing the oldest out. Tapping the log opens the codex entry of the newest discovery message still in it. A small **Build** icon button sits above Make, at the end of the message log; it opens the Build window ([ui](ui.md)). **Settings** (top right) holds Wait 1 h and the time model (and Pause in real-time); the game waits while they are open. The character window also holds the clock, except while an item action or a craft started from it is under way: the window stays open and time runs until the character is done.

- Bags (bundle and basket) take tiny, small and medium things, but nothing long or bulky: branches, firewood, palm leaves, spears and the axe stay out. An item's pop-up shows its name, its size (Tiny, Small, Medium, Large, Very large) and a short description; bags also say how many things they hold.
- Work planned on a hex further away counts only what is carried and what lies at that hex: a pile under the character's feet stays behind.

## Cells show what fits

Inventories in games are usually same-size slots (Minecraft, Don't Starve), weight or capacity (Project Zomboid), or shaped grids (Resident Evil 4, Tarkov: intuitive to look at, fiddly to pack, hard on a phone). We use a light version of the grid with only two shapes and no rotating or packing:

| Size | Cell |
|---|---|
| Tiny | a normal cell, a stack (also in a pocket) |
| Small | a normal cell, one in a pocket (a stack in bags and storage) |
| Medium | a normal cell; never in a pocket |
| Large | a **wide** cell (two cells' room); in the hands it spans both |
| Very large | the Dragged slot (wide) |

- **Pocket cells are drawn smaller**: a small cell takes only small and tiny things. Hands, bags and storage have normal cells; storage "big" cells are wide.
- **An armful** (two or more small or medium things in both hands) shows as one wide cell across both hands.
- **While dragging**, cells the thing could go to glow green and the rest fade.

## Look

Panels and buttons look like the pages of an old book: paper, brown edges, ink text (scenes/hud/palette.gd). Text drawn straight over the map (the clock, messages) stays light with a dark outline.
