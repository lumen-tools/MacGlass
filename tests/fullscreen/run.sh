#!/bin/bash
mkdir -p out
run() { # name args...
  n=$1; shift
  echo "===== VARIANT $n ($*) ====="
  ./overlay "$@" & OP=$!
  sleep 3
  ./fsapp & FP=$!
  sleep 8
  ./list > out/list-$n.txt
  fs=$(grep -c "fsapp" out/list-$n.txt)
  if grep -q " overlay " out/list-$n.txt; then echo "RESULT $n: ON SCREEN (fsapp windows: $fs)"; else echo "RESULT $n: HIDDEN (fsapp windows: $fs)"; fi
  head -1 out/list-$n.txt
  screencapture -x out/shot-$n.png || true
  kill $FP $OP; sleep 4
}
run A-window          0 0 0 0 0
run B-panel-nonact    1 1 0 0 0
run E-panel-plain     1 0 0 0 0
run F-panel-later     1 0 1 0 0
run G-later-activated 1 0 1 1 0
run H-titled-later-act 1 0 1 1 1
run I-titled-nonact-init-act 1 1 0 1 1
