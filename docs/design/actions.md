# Survival actions

Status: **discussing**. Which actions exist, and which milestone brings them.

Actions are data ([data/actions.json](../../data/actions.json)): each has a time cost, optional requirements (items, tools, a fire, a terrain) and effects. Related: [needs and health](health.md), [water](water.md), [inventory](inventory.md).

**M2** marks the proposed set for M2. Others wait for crafting (M3) or the living world (M4).

## Water
| Action | Notes | When |
|---|---|---|
| Drink from a source | Fresh water. Seawater is possible but makes dehydration worse | **M2** |
| Fill a container | | **M2** |
| Drink from a container | | **M2** |
| Boil water | A **metal container** + fire (the player gets a few metal containers). Other containers later ([water](water.md)) | **M2** |
| Collect rainwater | A container left out in the rain, or a leaf funnel | M4 (weather) |
| Open a coconut and drink | | M4 (world) |

## Food
| Action | Notes | When |
|---|---|---|
| Eat | Raw or cooked; raw risks stomach illness | **M2** |
| Gather | Fruit, coconuts, shellfish at low tide | M4 (world) |
| Fish | By hand in pools, then spear, line, trap | M4 (world) |
| Cook on a fire | | **M2** |
| Dry or smoke food | Preserves it | M3 (discovery) |

## Body temperature
| Action | Notes | When |
|---|---|---|
| Rest | See Rest below | **M2** |
| Cool off in water | Risky: venomous creatures | M4 (world) |
| Warm up by a fire | | **M2** |
| Dry clothes by a fire | | M4 (weather) |

## Rest
| Action | Notes | When |
|---|---|---|
| Sleep | Anywhere; better in a shelter, worse on wet ground | **M2** |
| Rest | Recover. Faster next to a tree, even faster in the shelter | **M2** |

## Treatment
| Action | Notes | When |
|---|---|---|
| Clean a wound | Boiled water is best, seawater is acceptable | **M2** |
| Bandage | Cloth from the crash; leaves and cord later | **M2** |
| Splint a fracture | Sticks + cord | M3 (crafting) |
| Make a crutch | | M3 (crafting) |
| Soak a sting in hot water | | M4 (venomous creatures) |

## Fire
| Action | Notes | When |
|---|---|---|
| Gather tinder | Dry grass or coconut husk fibre. Must stay dry | **M2** |
| Build a fireplace | A ring of stones, built once on a hex | **M2** |
| Light a fire | **Friction only** (no lighter: none on the plane). Needs 2 dry branches + tinder at a fireplace. **Chance-based**: better with dry materials, worse when tired; each attempt costs a lot of rest; practice helps | **M2** |
| Split a log | A log is too big for a fire: split it into firewood (6 pieces). Will need an axe (M3) | **M2** |
| Feed the fire | With dry branches (1 hour each) or firewood (2 hours each), not whole logs | **M2** |
| Bow drill | Much easier friction fire; needs cordage | M3 (discovery) |
| Make a signal fire | The bold rescue | M5 |

## Making fire

There is no lighter: the castaway has to work out how fire is made. The first fire is a real milestone.

- **The Pacific method is the fire plough**: a hardwood stick rubbed hard along a groove in a softer dry board until the dust smoulders. The hand drill (spinning a stick between the palms) and later the **bow drill** (needs cord, much easier) are the others.
- It is **hard**, harder in humid air, and needs **dead, dry wood** that wasn't lying on wet ground.
- The tiny ember needs **tinder** to become a flame.
- **Fireplace stones** keep the fire safe and out of the wind. Codex fact: wet or porous stones (from a stream) can crack or burst when heated, because the water inside turns to steam.

### Tinder and grass

Grass is worth gathering beyond fire:
- **Tinder** (M2). On the island the best tinder is **coconut husk fibre** (coir).
- **Bedding**: better sleep off the cold, wet ground (later).
- **Thatch** for the shelter roof (palm fronds even better) (later).
- **Cordage**: twisted fibres become string, leading to bundles, net bags, splints, the bow drill and the raft (M3).
- **Smoke**: green grass and leaves on a fire make thick white smoke, a signal (M5).

Tinder must be **dry**: after rain, tinder left in the open is useless; the shelter keeps it dry.

## Observe

A **long press** on any hex opens its menu with **Observe** as soon as the finger has been held long enough (about half a second), before it is lifted (a normal tap still walks to plain hexes). Observing takes 5 minutes from where the character stands and describes the hex: the terrain, what stands and lies there, and its state (a fire's time left, a shelter's condition, the mountain, a slope). Descriptions live in `data/descriptions.json`. Later: observing items too.

## Open questions

1. Is the M2 set right?
2. Fire numbers: base success chance, rest cost per attempt, how much practice helps (balancing).

## Doing something several times

Every action that can sensibly be done more than once has a **×** next to its button: in the hex menu, in an item's pop-up and on the Make tab. The button itself still does it once.

- **×** opens a counter: the action's name, − count + and **All N**, then Do it / Cancel. It starts at the most that makes sense right now: as much fuel as the fire still takes and you have at hand, as much as you can eat or drink, as many crabs or fish as there are (three throws per fish for the spear), as many gatherings as your hands, pockets and bag hold, as many things as the materials make. At most 20.
- The action is queued that many times and shows its progress ("Feeding the fire 2/5"). Before each round it checks it can go on; if not, it stops with the reason ("Stopped after 3 of 5: the fire is full."). Tapping elsewhere stops it, like any action.
- An item used up is replaced by another of the same kind from the hands, pockets, bag or storage at hand.
- The **×** only shows when more than one is possible. Actions that already do everything at once (cook, boil, smoke, fill) don't have it.

## Work with bare hands

Actions done with the hands (gathering branches, leaves, stones and tinder, catching crabs, gathering shellfish, drinking from the spring, the sea or a rain catcher, lighting a fire, climbing a palm) need the hands free. When one starts:

- A **fitting tool** carried anywhere goes into (or stays in) a hand and makes the work quicker (×0.6): an axe or a sharp edge for branches; a sharp edge for leaves, tinder and shellfish.
- More of the same thing stays in the hands: gathered stones go onto the armful of stones already held, until it is full; the rest goes on the ground.
- Everything else in the hands is put away into pockets or the bag if it fits, otherwise **put down on the ground** ("You put down the branches to free your hands.").
- This only happens when the work brings something into the hands (gathering, crabs, shellfish). Work that doesn't (drinking, lighting a fire, climbing a palm) puts things down for a moment and picks them up again, so the hands stay as they are.
- What is gathered goes into the free hands; what doesn't fit is left on the ground. With a tool in one hand an armful can't be held: it goes into pockets or the bag if it fits, otherwise on the ground, whole. A single thing goes into the free hand. Gathering several times builds a pile where you stand.
- Repeated hand gathering goes on while rest stays above 20. Its counter starts at one armful and shows about how much it brings ("≈ 4 stones").
- **Pick up** on a pile takes whatever fits into the hands, pockets and bag. If the hands are busy and the pile doesn't fit, what they hold goes into pockets and the bag first. Nothing is put down in the water: it lands on the nearest dry hex.
- Walking makes you a little thirstier than resting (×1.15); hard work twice as thirsty. Wet clothes chill only at night and in the rain.
