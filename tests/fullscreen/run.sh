#!/bin/bash
# MacGlass in an overlay mode (transparent Glass) must stay visible when another app goes fullscreen
# (fullscreen apps get their own Space, e.g. a browser playing a video in fullscreen).
# usage: tests/fullscreen/run.sh <MacGlass.app>
set -u
APP="$1"
DIR="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
swiftc -O "$DIR/fsapp.swift" -o "$WORK/fsapp"
swiftc -O "$DIR/onscreen.swift" -o "$WORK/onscreen"
PROFILE="$HOME/Library/Application Support/MacGlass/default.mgp"
mkdir -p "$(dirname "$PROFILE")"
[ -f "$PROFILE" ] && mv "$PROFILE" "$WORK/default.mgp.bak"
printf 'Clone "0"\nTransparent "1"\n' > "$PROFILE"
"$APP/Contents/MacOS/MacGlass" > "$WORK/macglass.log" 2>&1 & MG=$!
sleep 10
echo "--- before fullscreen"; "$WORK/onscreen" | grep -E "MacGlass|fsapp"
"$WORK/fsapp" & FS=$!
sleep 8
echo "--- other app in fullscreen"; "$WORK/onscreen" | tee "$WORK/list.txt" | grep -E "MacGlass|fsapp"
kill $FS $MG 2>/dev/null; sleep 2
rm -f "$PROFILE"; [ -f "$WORK/default.mgp.bak" ] && mv "$WORK/default.mgp.bak" "$PROFILE"
if ! grep -q "^fsapp 0 0 0" "$WORK/list.txt"; then
    echo "::warning::the test app did not go fullscreen - fullscreen test skipped"; exit 0
fi
if grep -q "^MacGlass 3 " "$WORK/list.txt"; then
    echo "PASS MacGlass overlay stays visible over a fullscreen app"
else
    echo "FAIL MacGlass overlay is hidden behind a fullscreen app"; exit 1
fi
