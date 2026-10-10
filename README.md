# Stone Age (working title)

A survival game for Android: isometric pixel art on hex tiles, action-time pacing, built with Godot 4.

- [Game concept](docs/game-concept.md): the big picture
- [Design docs](docs/design/): how each system works, one file per system
- [Roadmap](ROADMAP.md): Castaway (MVP), then Stone Age life

Status: **M2 (survival core)**, design discussion.

## Project layout

| Folder | What's in it |
|---|---|
| `core/` | Global systems (autoloads), such as the game clock |
| `scenes/` | Godot scenes, each with its script next to it (`main`, `world`, `characters`, `hud`) |
| `data/` | Game content as data files (maps now; items and discoveries later) |
| `art/placeholder/` | Generated placeholder pixel art and the hex tileset |
| `tools/` | Editor-side scripts, not exported into the game |
| `docs/` | Design documents |

## Setup

- Godot **4.7.2** (standard, not .NET) with its export templates installed
- Android SDK and a JDK (the ones bundled with Android Studio work; Godot detects them)

## Common commands

Run these from the project folder. `godot` means the Godot console executable.

Regenerate the island map (`data/maps/island.json`; the same seed gives the same island):

```bash
python tools/generate_island.py
```

Regenerate the placeholder art:

```bash
godot --headless --path . --script res://tools/generate_placeholders.gd
```

Build a debug APK into `build/`:

```bash
godot --headless --path . --export-debug Android build/stone-age-debug.apk
```

Install it on a connected phone:

```bash
adb install -r build/stone-age-debug.apk
```
