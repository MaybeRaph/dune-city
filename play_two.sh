#!/bin/bash
# Try playing together on one computer: two windows, two players. In the second one, join with 127.0.0.1 as the code.
G=~/Downloads/Godot.app/Contents/MacOS/Godot; cd "$(dirname "$0")"
$G --path game --resolution 1280x720 --windowed -- profile=1 & $G --path game --resolution 1280x720 --windowed -- profile=2 & wait
