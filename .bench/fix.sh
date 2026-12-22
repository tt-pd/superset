#!/usr/bin/env bash
set -euo pipefail
M="$RUNNER_TEMP/main"; F="$RUNNER_TEMP/fix"; A="$RUNNER_TEMP/a.zst"; R="$RUNNER_TEMP/r"
export FAST_CACHE_METRICS_FILE="$RUNNER_TEMP/metrics.jsonl"
bun --version
bun "$M/bench/worker.ts" --mode save-ours --workspace "$GITHUB_WORKSPACE" --archive "$A" --root superset-frontend/node_modules
clean() { sudo rm -rf "$R"; mkdir -p "$R"; sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'; }
manifest() { (cd "$R/out" && find . -type f -print0 | sort -z | xargs -0 sha256sum; find . -printf '%p %y %m %s %l\n' | grep -v ' d ' | sort) | sha256sum; }
for i in $(seq 1 9); do
  V=(main fix fixnogc); for j in 0 1 2; do v=${V[$(( (i + j) % 3 ))]}
    d=$M; gc=10000; [ $v != main ] && d=$F; [ $v = fixnogc ] && gc=0
    clean
    FAST_CACHE_GC_EVERY=$gc /usr/bin/time -f "TIME restore $v $i wall=%e user=%U sys=%S rssKB=%M" bun "$d/bench/worker.ts" --mode restore-ours --workspace "$R" --archive "$A"
    [ $i = 1 ] && echo "MANIFEST $v $(manifest)"
  done
done
