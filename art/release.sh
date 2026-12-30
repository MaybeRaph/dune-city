#!/bin/bash
# Builds what friends can play:  art/release.sh mac   and   art/release.sh windows GODOT_WIN64.exe
# Each is Godot itself plus the game's files, so no export templates are needed. The results land in art/tmp/release.
set -euo pipefail
cd "$(dirname "$0")/.."; G=~/Downloads/Godot.app; V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot); O=art/tmp/release; mkdir -p $O
files() { # the game without tests, tools, editor files and pictures the game reads in their first form anyway
	mkdir -p "$1"; rsync -a --delete --exclude tests --exclude tools --exclude .DS_Store --exclude '.godot/editor' --exclude '.godot/shader_cache' --exclude '*.ctex' game/ "$1/"
	$G/Contents/MacOS/Godot --headless --audio-driver Dummy --script art/release/licenses.gd -- "$PWD/$O/licenses.txt" >/dev/null 2>&1 || true; [ -s $O/licenses.txt ]
}
case ${1:-} in
mac)
	A=$O/dune-city.app; rm -rf $A; mkdir -p $A/Contents/MacOS $A/Contents/Resources; cp $G/Contents/MacOS/Godot $A/Contents/MacOS/Godot; files $A/Contents/Resources/game; cp $O/licenses.txt $A/Contents/Resources/
	clang -O2 -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 -o $A/Contents/MacOS/dune-city art/release/launcher.c
	T=$O/icon.iconset; rm -rf $T; mkdir -p $T; for s in 16 32 128 256 512; do sips -z $s $s art/release/icon.png --out $T/icon_${s}x$s.png >/dev/null; sips -z $((s*2)) $((s*2)) art/release/icon.png --out $T/icon_${s}x$s@2x.png >/dev/null; done; iconutil -c icns $T -o $A/Contents/Resources/icon.icns
	P=$A/Contents/Info.plist; cat > $P <<X
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>dune-city</string><key>CFBundleIdentifier</key><string>game.dune-city</string><key>CFBundleName</key><string>dune-city</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>$V</string><key>CFBundleVersion</key><string>$V</string><key>CFBundleIconFile</key><string>icon</string>
<key>LSMinimumSystemVersion</key><string>11.0</string><key>NSHighResolutionCapable</key><true/><key>LSApplicationCategoryType</key><string>public.app-category.strategy-games</string>
<key>LSArchitecturePriority</key><array><string>arm64</string><string>x86_64</string></array><key>NSLocalNetworkUsageDescription</key><string>To find and join friends' worlds on your network.</string>
</dict></plist>
X
	xattr -cr $A; codesign -f -s - $A/Contents/MacOS/Godot 2>/dev/null; codesign -f -s - $A 2>/dev/null; codesign --verify --deep $A
	rm -f $O/dune-city-$V-mac.zip; ditto -c -k --norsrc --keepParent $A $O/dune-city-$V-mac.zip; ls -la $O/dune-city-$V-mac.zip;;
windows)
	[ -f "$2" ]; W=$O/dune-city-$V-windows; rm -rf $W; files $W; cp "$2" $W/dune-city.exe; cp $O/licenses.txt $W/; (cd $O; rm -f dune-city-$V-windows.zip; zip -q -r -X dune-city-$V-windows.zip dune-city-$V-windows); ls -la $O/dune-city-$V-windows.zip;;
*) sed -n 2,3p art/release.sh; exit 1;;
esac
