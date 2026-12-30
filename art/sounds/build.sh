#!/bin/sh
# Builds the sounds from the recordings in raw/, checks them, and makes the page to listen to them. build.sh [name or group ...] builds only those.
cd "$(dirname "$0")" && P=$(ls /Applications/Blender.app/Contents/Resources/*/python/bin/python3.* | head -1) && "$P" build.py "$@" && "$P" check.py | tail -1 && "$P" scene.py && "$P" page.py
