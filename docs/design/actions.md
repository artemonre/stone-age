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
| Boil water | Container + fire; containers differ in heat resistance ([water](water.md)) | **M2** |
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
| Rest | One action; the place matters: shade (a tree, the shelter) cools down, the open beach at noon doesn't | **M2** (shared with Rest below) |
| Cool off in water | Risky: venomous creatures | M4 (world) |
| Warm up by a fire | | **M2** |
| Dry clothes by a fire | | M4 (weather) |

## Rest
| Action | Notes | When |
|---|---|---|
| Sleep | Anywhere; better in a shelter, worse on wet ground | **M2** |
| Rest | Shorter, no sleep; also cools down in shade | **M2** |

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
| Light a fire | The crash lighter at first; friction methods later | **M2** |
| Feed the fire | | **M2** |
| Make a signal fire | The bold rescue | M5 |

## Open questions

1. Is the M2 set right?
2. Where shade comes from: trees and the shelter only, or also rocks and the time of day?
