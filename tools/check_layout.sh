#!/bin/sh
# Checks that no HUD screen leaves the screen, at a few common phone sizes and a tablet (in dp). Run from the project folder; set GODOT to the Godot console executable.
GODOT=${GODOT:-/c/Android/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}
for size in 360x800 393x873 412x915 800x1280; do
	for dp in 1.0; do
		result=$(STONEAGE_DP=$dp "$GODOT" --path . --resolution $size --script res://tools/check_layout.gd 2>&1 | grep -E "^  |TOTAL")
		echo "$size dp $dp: $(echo "$result" | grep TOTAL)"
		echo "$result" | grep -v TOTAL
	done
done
