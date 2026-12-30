#!/bin/bash
# All rules tests side by side, a few seconds.
G=~/Downloads/Godot.app/Contents/MacOS/Godot; cd "$(dirname "$0")/.."; T=$(mktemp -d)
for t in rules water desert stages coop weather refuge gather convoy folk; do (perl -e 'alarm 90; exec @ARGV' $G --headless --audio-driver Dummy --path game --script res://tests/$t.gd </dev/null 2>&1 | grep -vE "RID|leak|^$|   at:|Godot Eng" | cut -c1-420 > $T/$t) & done; wait; head -n 100 $T/rules $T/water $T/desert $T/stages $T/coop $T/weather $T/refuge $T/gather $T/convoy $T/folk
