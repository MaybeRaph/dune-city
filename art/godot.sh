#!/bin/bash
# Run the game for tests: LIMIT seconds, then stop. Refuses to start if the script has errors.
G=~/Downloads/Godot.app/Contents/MacOS/Godot; D="$(cd "$(dirname "$0")/../game" && pwd)"
e=$($G --headless --path "$D" --check-only --script res://scripts/main.gd 2>&1 | grep -A2 -E "SCRIPT ERROR|Parse Error"); [ -z "$e" ] || { echo "$e"; exit 1; }
exec perl -e 'alarm shift; exec @ARGV' ${LIMIT:-40} $G --audio-driver Dummy --path "$D" "$@"
