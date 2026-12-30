#!/bin/zsh
# Milliseconds each part of the picture costs, plus triangle counts. art/ablate.sh "case,case" [extra game args]   Stops itself after 75 s.
cd "${0:h}/.."; for k in $(seq 12); do [ "$(notifyutil -g com.apple.system.thermalpressurelevel | awk '{print $2}')" = 0 ] && break; sleep 5; done
o=$(mktemp); ~/Downloads/Godot.app/Contents/MacOS/Godot --audio-driver Dummy --path game --rendering-method mobile -- bench=ablate views=play scale=0.75 "only=all on,$1" "${@:2}" > $o 2>&1 & P=$!
for i in $(seq 75); do kill -0 $P 2>/dev/null || break; grep -q "Parse Error" $o && kill $P; sleep 1; done; kill $P 2>/dev/null; grep -E "ABLATE|COUNT scene|rror" $o | cut -c1-200; rm $o
