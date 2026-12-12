#!/bin/zsh
# Proves every lemma of a Tamarin model in parallel, one process per lemma.
# usage: ./prove.sh [MODEL] [TIMEOUT_SECONDS]
MODEL=${1:-tls13.spthy}
TIMEOUT=${2:-1800}
cd "$(dirname "$0")"
mkdir -p logs
LEMMAS=($(grep -E '^lemma ' "$MODEL" | sed -E 's/^lemma ([A-Za-z0-9_]+).*/\1/'))

run_one() {
  local L=$1 log=logs/${MODEL%.spthy}_$1.txt
  tamarin-prover --prove="$L" "$MODEL" > "$log" 2>&1 &
  local pid=$!
  ( sleep "$TIMEOUT"; kill $pid 2>/dev/null ) &
  local watchdog=$!
  wait $pid 2>/dev/null
  kill $watchdog 2>/dev/null
  local line=$(grep -E "^  $L \(" "$log" | tail -1)
  echo "${line:-  $L: not finished within ${TIMEOUT}s}"
}

for L in $LEMMAS; do run_one "$L" & done
wait
