#!/bin/bash
# Runs menu actions in the live app (normal window and transparent Glass) and checks that MacGlass survives.
# usage: tests/actions/run.sh <MacGlass.app>
set -u
APP="$1"
PROFILE="$HOME/Library/Application Support/MacGlass/default.mgp"
REPORTS="$HOME/Library/Logs/DiagnosticReports"
mkdir -p "$(dirname "$PROFILE")"
fail=0
for mode in normal transparent; do
  rm -f "$PROFILE"
  if [ $mode = transparent ]; then printf 'Clone "0"\nTransparent "1"\nPixelSize "2"\n' > "$PROFILE"; else printf 'PixelSize "2"\n' > "$PROFILE"; fi
  echo "===== $mode"
  MACGLASS_TEST_ACTIONS="pixel:3,default,closewin,pixel:4,default" "$APP/Contents/MacOS/MacGlass" & MG=$!
  sleep 16
  if kill -0 $MG 2>/dev/null; then echo "PASS $mode: MacGlass still running"; kill $MG; else wait $MG; echo "FAIL $mode: MacGlass ended (exit $?)"; fail=1; fi
  sleep 2
done
rm -f "$PROFILE"
for f in "$REPORTS"/MacGlass*; do [ -f "$f" ] && { echo "===== crash report $f"; head -c 20000 "$f"; echo; }; done
exit $fail
