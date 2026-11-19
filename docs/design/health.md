# Needs, health and conditions

Status: **designed**, numbers to be set while balancing.

## Needs

Four needs drain over time. Each has its own time scale, following the "rule of threes" (about 3 hours without shelter in harsh weather, 3 days without water, 3 weeks without food).

| Need | Drains from | Restored by |
|---|---|---|
| **Body temperature** | Two-sided: *too hot* (sun, heat, hard work at noon) and *too cold* (rain, wet clothes, wind at night, winter) | Shade, water, fire, shelter, dry clothes |
| **Water** | Time, heat, **hard work** (walking, chopping, splitting, building, friction fire: twice as fast), stomach illness | Drinking safe water |
| **Food** | Time, hard work | Eating |
| **Rest** | Being awake, hard work | Sleeping, resting |

- Close to the temperature limits the player is warned once: "You're shivering. Get dry, find shelter or a fire." / "You're overheating. Find shade and drink."
- A need at its limit becomes a **need state** that damages health: *heatstroke*, *hypothermia*, *dehydration*, *starvation*, *exhaustion*. These are not separate conditions; they are what an empty (or overflowing) bar means.
- Body temperature is one bar for both modes: heat is the main danger in Castaway, cold in Stone Age life.

## Hunger

The food bar's first half empties in about **1 day**, the second half in about **3 more days**. After that, the days without food count.

| Stage | When | Effects | Eating fills |
|---|---|---|---|
| Fed | Food bar above half | — | 100% |
| **Hungry** | Food bar below half (~day 1) | Mostly just disturbing: an icon and a message | 90% |
| **Very hungry** | Food bar empty (~day 4) | Weak: hard work costs 1.5× rest, the body feels colder, health drops slowly (0.15/h). **Sleep still heals** ("sleeping over hunger"); resting awake doesn't | 80% |
| **Starving** | 3 days later (~1 week) | Health drops faster (0.35/h) and **sleep no longer heals** (other healing, like medicine later, still works) | 70% |
| Death | 3 weeks without food | Whatever the health (not in X-man mode). From full health, starving kills around day 17–18 | |

- Any food counts (a snack too); eating anything resets the days without food.
- Hunger shows as a condition icon next to the health bar and in the Body tab.

Real-world background: hunger pangs are worst in the first 1–3 days, then fade; weakness, feeling cold and slow healing follow; after about a week the body breaks down muscle; about three weeks is the classic limit (it varies a lot).

## Health

- **Health** decides life and death. Need states and conditions damage it.
- **Rest heals health**, but only when the other needs are fine and **no condition is active**.
- **Asleep, hunger and thirst go slower**: 60% of the awake rate (added 2026-11-19; the body burns
  about a third less in sleep).
- **Sleeping halves every kind of health loss** (hunger, thirst, cold, heat, bleeding, illness...).
- **Where you rest matters**: resting next to a tree recovers faster, in the shelter even faster.
- **Death**: when health reaches zero the game is over, with the cause ("You died of thirst on day 3") and **Start again**. Below 15 health the player is warned.
- **X-man mode**: a switch in the Body tab. There is no health at all and nothing can kill; needs, conditions and everything else work as usual.

## Conditions

Every condition works the same way, so there is one mechanic to build and to learn:

- **Severity**: mild → serious → critical.
- **It worsens if untreated** and **improves with treatment plus rest**.
- **Effects** come from a short shared list: health drain, faster need drain, a blocked hand slot, slower walking, no heavy work.

### The start set

| Condition | Cause | Main effect | Treatment |
|---|---|---|---|
| **Wound** (small / deep) | Cuts, falls, animals | Small: minor. Deep: **bleeding**, fast health drain | Clean, then bandage; rest. Deep: wash quickly and bandage, it bleeds until bandaged. Washing a bandaged wound takes the bandage off (a new one is needed) |
| **Infection** | A wound left uncleaned | Fever, health drain; can kill | Clean (or boiled) water, rest |
| **Fracture** (arm / leg) | Falls, accidents | Arm: **one hand slot blocked**. Leg: **much slower walking**, no dragging or heavy carrying | Splint (a branch and cloth); long rest. A crutch for a leg later |
| **Stomach illness** | Raw or spoiled food, unsafe water | **Water drains 3× faster** (vomiting, diarrhoea). Heals in about **1 day** with good care (water and rest above half, no hard work; easy actions are fine), about 2 days otherwise. Catching it again adds half a day, up to **2 days** at most | Safe water, rest, no hard work |
| **Poisoned** (toxin / venom) | Toxic plants and mushrooms, venomous animals | Health drain by severity; some sources are deadly | Rest, water; hot water for some venoms |

Notes:
- **Deep wounds are survivable**, even alone, if the bleeding is stopped at once and the wound stays clean. Stone Age skeletons show people survived terrible injuries (the Neanderthal Shanidar 1 lived for years with a crushed skull, a blind eye and a withered arm, cared for by others).
- **Healing of injuries**:
  - *Small wound*: heals by itself (~30 h); a bandage (×1.5) and rest (~12 h) speed it up.
  - *Deep wound*: bleeds and doesn't heal until bandaged; then it heals **only during rest and sleep**, about 24 h of it in all (1 day resting all the time, ~3 days with normal sleep).
  - *Fractures*: heal only while the limb rests. **Unsplinted, only sleep counts**: about 80 h of sleep, ~10 days. Splinted, healing is a third faster (about 60 h of rest) and counts much more often: ~3 days. Splinted, a leg rests whenever the character isn't walking, an arm whenever there is no hard work (chopping, building...). Splint = a branch and cloth (or the first-aid kit).
- A broken arm drops what that hand held the moment it happens; a single item moves to the good hand if it is free.
- **No open fractures.** Healed fractures are common in Stone Age skeletons.
- **Infection is a consequence**, not a cause: any uncleaned wound can turn into one. Before antibiotics, infected wounds were among the biggest killers.
- **Stomach illness is the main real castaway illness**; the danger is dehydration. Links to containers with unknown contents ([inventory](inventory.md)) and to [water safety and treatment](water.md).
- **Toxic plants and mushrooms**: most make you sick, some (like the death cap) kill, with symptoms that appear late. Lesson: don't eat what you don't know.
- **Venom varies a lot.** Stonefish and stingray stings are extremely painful but rarely deadly, and hot water really helps (heat breaks the venom down). Cone snails, sea snakes and box jellyfish can kill. The gameplay is mostly avoidance: careful steps on the reef at low tide.

### Later

- **Instant conditions** for toxins and venom, if we want them separate: what to do *in the moment* of a bite or sting (for example: get out of the water, hot water, keep still), before the longer illness, which then works like the conditions above.
- More conditions only when the game needs them. Not a million.

## UI

- **Always on screen**: health and the four needs.
- The Body tab shows each condition's **trend and time left**: *getting better · about 18 h left*, *getting worse*, *not changing*. A condition caught again says so: "Stomach illness gets worse."
- **Active conditions** show as **small icons above the health bar** (for example a red drop for bleeding), so a problem is never missed. Tapping one opens the character window.
- **Character window**: conditions in detail (severity, cause, what helps), plus the [inventory](inventory.md).
- To check after building: how much screen space is left.

## Open questions

1. **Time scale**: realistic healing is long (a fracture about 6 weeks). If a Castaway game lasts about 30–60 game days, healing times will need compressing.
2. **Drain and healing rates**: decided while balancing.
3. **Actions**: see [actions](actions.md).
