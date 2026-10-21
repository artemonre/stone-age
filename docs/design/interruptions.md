# Interruptions and the sun

Status: **M4, built 2026-10-21.** Waiting for play-testing.

Until now every action ran to its end: nothing stopped an 8-hour sleep or a 3-hour lean-to.
Dangers (M4: animals, storms, the tide) need a way to stop what the character is doing.

## The sun

- **Sunrise 6:00, sunset 18:30**, fixed for now (the island is in the tropics: the day length
  hardly changes over the year). Everything that depends on day and night reads them from one
  place (`GameClock`), so Part 2 can make them change with the seasons.
- Night (for the cold, wet clothes, the light) is from sunset to sunrise.

## What interrupts

For now everything **stops and asks** (the game pauses, in both time models); we'll see later
what can be just a message.

| Cause | When | Asked again |
|---|---|---|
| A need becomes critical | very thirsty, very hungry, too cold or hot, exhausted; not when the action is what helps (drinking when thirsty, sleeping when exhausted) | after it has been fine again |
| The fire won't last | doing something at a fire (cooking, boiling, smoking) and the fire won't burn until it's done: usually right at the start, so you can feed it first (2 minutes; a branch burns about an hour, firewood two) | after the fire has been fed enough |
| The fire went out | the work at it can't go on: it just stops (nothing to decide), with a message | — |
| Sunset | it gets dark while working (not while resting or sleeping) | the next day |
| A bad injury | a deep wound or a fracture during the work; injuries now happen at a moment during the work, not at its end. A small cut is only a message | — |

## The pop-up

- The reason and **Continue** / **Stop**. Continue goes on with the action and with all the rounds
  still planned; Stop drops them. More choices can come later (Feed the fire, Run).
- The inventory can be opened while it waits: the pop-up hides. Doing anything there (drinking,
  eating, moving things) counts as Stop; just looking and closing brings the pop-up back.
- Choosing another action (the hex menu) also stops the current one, as before.

## Work keeps its progress

- Interrupted or stopped work that can be picked up again keeps what was done: building,
  chopping, splitting logs, cooking, smoking, boiling, making things. Doing the same thing again
  at the same place goes on from there ("You carry on"). Half-done work is forgotten after a day.
- Sleep and rest just stop: they pay off as they go anyway.

## Sleep

- Sleep lasts until the character is rested or until sunrise, whichever comes first (a nap in
  the day ends when rested), and of course until something interrupts it.
