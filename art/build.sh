#!/bin/bash
# Rebuild art. ./art/build.sh [kit machines textures near far layout | s2near s2far s3near s3far s4near s4far | d1near d1far ... d4far | planet]   Strips and independent parts run four at a time.
cd "$(dirname "$0")/.."; export B=/Applications/Blender.app/Contents/MacOS/Blender; P=${*:-kit machines textures near far layout}
run(){ local o; if [[ $1 = face:* || $1 = tiles || $1 = merge ]]; then o=$($B -b --python-exit-code 1 -P art/planet.py -- $1 2>&1); elif [ $1 = kit ] || [ $1 = machines ]; then o=$($B -b --python-exit-code 1 -P art/$1.py 2>&1); else o=$($B -b --python-exit-code 1 -P art/world.py -- $1 2>&1); fi; local r=$?; echo "$o" | grep -E "FACE|TILE|CITY|Error|Traceback|line [0-9]+, in <mod"; [ $r = 0 ] || { echo "FAILED $1"; return 255; }; }
export -f run; a=(); b=()
for p in $P; do case $p in near|far|s[234]near|s[234]far|d[1234]near|d[1234]far) a+=($p:0 $p:1 $p:2 $p:3); b+=($p);; layout) L=1;; planet) a+=(tiles face:0 face:1 face:2 face:3 face:4 face:5); b+=(merge);; *) a+=($p);; esac; done
go(){ [ $# = 0 ] || printf '%s\n' "$@" | xargs -P ${JOBS:-4} -I{} bash -c 'run {}'; }
go ${a[@]} && go ${b[@]} && { [ -z $L ] || run layout; } && echo "ART OK: $P" || { echo "ART FAILED"; exit 1; }
