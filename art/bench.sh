#!/bin/bash
# Frame times at 4K, one run at a time. ./art/bench.sh RENDERER seconds|ablate views [extra args]
R=$1; S=$2; V=$3; shift 3; echo "== $R $*"; "$(dirname "$0")/godot.sh" --rendering-method $R -- bench=$S views=$V "$@" 2>&1 | grep -E "BENCH|ABLATE|SCRIPT ERROR|SHADER ERROR|Parse"
