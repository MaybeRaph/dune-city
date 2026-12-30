#!/bin/bash
# Old against new, turn about, so other apps and heat hit both alike. ./art/ab.sh REF_GAME_DIR views [rounds]
cd "$(dirname "$0")/.."; G=~/Downloads/Godot.app/Contents/MacOS/Godot
for r in $(seq ${3:-3}); do for w in "$1" game; do
 for t in $(seq 12); do u=$(ioreg -r -c IOAccelerator -d 1 | grep -oE '"Device Utilization %"=[0-9]+' | grep -oE '[0-9]+$'); [ "$u" -lt 30 ] && break; sleep 1; done # wait for other apps to leave the graphics chip alone
 $G --audio-driver Dummy --path "$w" --rendering-method mobile -- bench=1.5 views=$2 2>&1 & p=$!; ( sleep 60; kill $p 2>/dev/null ) >/dev/null 2>&1 & k=$!; wait $p; kill $k 2>/dev/null
done | awk -v r=$r '/^BENCH/{v=$2; if(v in a) printf "%s %.2f %.2f\n",v,a[v],$4; else a[v]=$4}'; done | awk '{o[$1]=o[$1]" "$2; n[$1]=n[$1]" "$3; if(!($1 in O)||$2<O[$1])O[$1]=$2; if(!($1 in N)||$3<N[$1])N[$1]=$3; d[$1]+=$3-$2; c[$1]++} END{for(v in o) printf "%-10s before %.2f  after %.2f  mean change %+.2f ms  |%s |%s\n",v,O[v],N[v],d[v]/c[v],o[v],n[v]}'
