#!/bin/bash
# Pictures of the test scene. ./art/shot.sh OUTDIR view[:time],... [extra args]
O=$1; V=$2; shift 2; mkdir -p "$O"; "$(dirname "$0")/godot.sh" -- shot=$V out="$O" "$@" 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|Parse|gd:|gdshader" | head -20
