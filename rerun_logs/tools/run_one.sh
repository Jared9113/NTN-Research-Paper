#!/bin/bash
# Usage: run_one.sh <script-name-without-.m> [max_attempts]
# Runs one script in a fresh MATLAB batch session, logs to rerun_logs/<s>.log,
# appends "<script>\t<status>\t<attempts>\t<seconds>" to rerun_logs/status.tsv.
MATLAB="/c/Program Files/Polyspace/R2019a/bin/matlab.exe"
REPO="C:/Users/Hp/Documents/NTN_LEO_Simulation"
cd "$REPO" || exit 1
s="$1"; max="${2:-3}"
log="rerun_logs/$s.log"; : > "$log"
t0=$(date +%s); a=0; rc=1
while [ $a -lt $max ]; do
  a=$((a+1))
  echo "=== $s attempt $a  start $(date '+%F %T') ===" >> "$log"
  "$MATLAB" -batch "addpath('$REPO/rerun_logs/tools'); run('$s.m'); save_base_ws('rerun_logs/ws/${s}_ws.mat');" >> "$log" 2>&1
  rc=$?
  echo "=== $s attempt $a  end $(date '+%F %T')  exit=$rc ===" >> "$log"
  [ $rc -eq 0 ] && break
done
t1=$(date +%s)
st=OK; [ $rc -ne 0 ] && st="FAILED(exit=$rc)"
printf "%s\t%s\t%d\t%d\n" "$s" "$st" "$a" "$((t1-t0))" >> rerun_logs/status.tsv
echo "$s $st attempts=$a secs=$((t1-t0))"
