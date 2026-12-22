#!/usr/bin/env bash
# usage: split.sh <root> <config>...   config = name:ENV=V,ENV=V
set -euo pipefail
ROOT="$1"; shift; N="$RUNNER_TEMP/new"
export FAST_CACHE_METRICS_FILE="$RUNNER_TEMP/metrics.jsonl"
CFG=("$@"); n=${#CFG[@]}
ls -A "$ROOT" | wc -l
save() { # config temperature round
  local name=${1%%:*} envs=${1#*:}
  [ $2 = cold ] && { sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'; }
  env $(echo "$envs" | tr ',' ' ') /usr/bin/time -f "TIME save-$2 $name $3 wall=%e user=%U sys=%S rssKB=%M" bun "$N/bench/worker.ts" --mode save-http --workspace "$GITHUB_WORKSPACE" --archive "$RUNNER_TEMP/x" --root "$ROOT" >/dev/null
  echo "METRIC save-$2 $name $3 $(tail -1 "$FAST_CACHE_METRICS_FILE")"
}
save "${CFG[0]}" warm 0
for i in 1 2 3 4 5; do for ((j=0;j<n;j++)); do save "${CFG[$(( (i+j)%n ))]}" warm $i; done; done
for i in 1 2 3; do for ((j=0;j<n;j++)); do save "${CFG[$(( (i+j)%n ))]}" cold $i; done; done
