#!/usr/bin/env bash
# usage: head.sh <root>
set -euo pipefail
ROOT="$1"; O="$RUNNER_TEMP/old"; N="$RUNNER_TEMP/new"; A="$RUNNER_TEMP/a.zst"; R="$RUNNER_TEMP/r"; P="$RUNNER_TEMP/prof"; mkdir -p "$P"
export FAST_CACHE_METRICS_FILE="$RUNNER_TEMP/metrics.jsonl"
last() { tail -1 "$FAST_CACHE_METRICS_FILE"; }
cold() { sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'; }
save() { # label dir temperature round
  [ $3 = cold ] && cold
  /usr/bin/time -f "TIME save-$3 $1 $4 wall=%e user=%U sys=%S rssKB=%M" bun "$2/bench/worker.ts" --mode save-http --workspace "$GITHUB_WORKSPACE" --archive "$A.x" --root "$ROOT" >/dev/null
  echo "METRIC save-$3 $1 $4 $(last)"
}
bun --version; du -sh "$ROOT"
bun "$N/bench/worker.ts" --mode save-ours --workspace "$GITHUB_WORKSPACE" --archive "$A" --root "$ROOT"
save warmup "$N" warm 0
for i in $(seq 1 7); do
  if (( i % 2 )); then save old "$O" warm $i; save new "$N" warm $i; else save new "$N" warm $i; save old "$O" warm $i; fi
done
for i in 1 2 3; do
  if (( i % 2 )); then save old "$O" cold $i; save new "$N" cold $i; else save new "$N" cold $i; save old "$O" cold $i; fi
done
for i in $(seq 1 7); do
  V=(old new); (( i % 2 )) || V=(new old)
  for v in "${V[@]}"; do d=$O; [ $v = new ] && d=$N; sudo rm -rf "$R"; mkdir -p "$R"; cold
    /usr/bin/time -f "TIME restore $v $i wall=%e user=%U sys=%S rssKB=%M" bun "$d/bench/worker.ts" --mode restore-ours --workspace "$R" --archive "$A"
  done
done
save warmup "$N" warm 9 >/dev/null
bun --cpu-prof-md --cpu-prof-dir="$P/save" "$N/bench/worker.ts" --mode save-http --workspace "$GITHUB_WORKSPACE" --archive "$A.x" --root "$ROOT" >/dev/null
sudo rm -rf "$R"; mkdir -p "$R"; cold
bun --cpu-prof-md --cpu-prof-dir="$P/restore" "$N/bench/worker.ts" --mode restore-ours --workspace "$R" --archive "$A"
