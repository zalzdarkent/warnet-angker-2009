#!/usr/bin/env sh
# tools/shoot.sh <round-dir> : captures the fixed shot plan
d=${1:-qa/art/r0}; mkdir -p $d
S="timeout 100 godot --path . res://tools/Shot.tscn --"
$S res://scenes/SplashIntro.tscn $d/splash1.png 80 9999 0 2>&1 | grep -i "error" | head -3
$S res://scenes/SplashIntro.tscn $d/splash2.png 80 9999 1 2>&1 | grep -i "error" | head -3
$S res://scenes/SplashIntro.tscn $d/splash3.png 80 9999 2 2>&1 | grep -i "error" | head -3
$S res://scenes/MainMenu.tscn $d/menu.png 90 2>&1 | grep -i "error" | head -3
$S res://scenes/WarnetMain.tscn $d/game_a.png 90 0 2>&1 | grep -i "error" | head -3
$S res://scenes/WarnetMain.tscn $d/game_b.png 90 90 2>&1 | grep -i "error" | head -3
$S res://scenes/WarnetMain.tscn $d/game_c.png 90 180 2>&1 | grep -i "error" | head -3
$S res://scenes/WarnetMain.tscn $d/game_d.png 90 270 2>&1 | grep -i "error" | head -3
