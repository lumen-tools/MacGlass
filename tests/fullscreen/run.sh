#!/bin/bash
set -x
mkdir -p out
for v in A B C D; do
  echo "===== VARIANT $v ====="
  ./overlay $v & OP=$!
  sleep 2
  ./fsapp & FP=$!
  sleep 8
  ./list > out/list-$v.txt; cat out/list-$v.txt
  screencapture -x out/shot-$v.png || true
  # check: is overlay on screen while fsapp is fullscreen?
  if grep -q "^.* overlay " out/list-$v.txt; then echo "RESULT $v: overlay ON SCREEN"; else echo "RESULT $v: overlay HIDDEN"; fi
  kill $FP $OP; sleep 4
done
