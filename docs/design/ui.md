# UI, menus and layouts

Status: **open, planned for M4.** Nothing here is built yet.

The HUD works, but it was built one piece at a time while the systems grew. Before M4 adds
more actions, it needs a proper pass on menus and layouts as a whole.

## Known problems

- **The hex menu overflows.** Some hexes offer so many actions that the list runs off the
  screen. This happens with a fire next to a pile, a palm and water, for example. It will get worse as
  M4 adds animals, tides and more resources.
- **Scrolling is not the answer.** A list of actions you have to scroll hides the right one,
  and it's slow with one hand.

## Suggestions for the hex menu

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
