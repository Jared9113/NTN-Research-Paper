#!/bin/bash
# Usage: run_defer_experiment.sh <N_MC> <RUN_TAG>   (runs 3 areas in parallel, retries crashed areas, then merges)
MATLAB="/c/Program Files/Polyspace/R2019a/bin/matlab.exe"
cd "C:/Users/Hp/Documents/NTN_LEO_Simulation"
NMC=$1; TAG=$2
area_lane() {
  A=$1; a=0
  while [ $a -lt 10 ]; do
    a=$((a+1)); echo "=== area ${A}km attempt $a start $(date '+%F %T') ==="
    "$MATLAB" -batch "N_MC=$NMC; RUN_TAG='$TAG'; AREA_LIST=$A; experiment_defer_rule"; rc=$?
    echo "=== area ${A}km attempt $a end $(date '+%F %T') exit=$rc ==="
    [ $rc -eq 0 ] && break
  done
}
for A in 100 400 800; do area_lane $A > defer_logs/experiment_defer_rule${TAG}_${A}km.out 2>&1 & sleep 3; done
wait
"$MATLAB" -batch "N_MC=$NMC; RUN_TAG='$TAG'; AREA_LIST=[]; experiment_defer_rule" > defer_logs/experiment_defer_rule${TAG}_merge.out 2>&1
echo "merge exit=$?"
