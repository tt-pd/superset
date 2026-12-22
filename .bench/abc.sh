#!/usr/bin/env bash
# usage: abc.sh <root> <config>...   config = name:dir:ENV=V
set -euo pipefail
ROOT="$1"; shift
export FAST_CACHE_METRICS_FILE="$RUNNER_TEMP/metrics.jsonl"
CFG=("$@"); n=${#CFG[@]}; R="$RUNNER_TEMP/r"
manifest() { (cd "$1" && find . -type f -print0 | sort -z | xargs -0 sha256sum; find . ! -type d -printf '%p %y %m %s %l\n' | sort) | sha256sum; }
bun --version
bun "$RUNNER_TEMP/C/bench/worker.ts" --mode save-ours --workspace "$GITHUB_WORKSPACE" --archive "$RUNNER_TEMP/c.zst" --root "$ROOT"
mkdir -p "$R"; bun "$RUNNER_TEMP/C/bench/worker.ts" --mode restore-ours --workspace "$R" --archive "$RUNNER_TEMP/c.zst"
echo "MANIFEST source $(manifest "$GITHUB_WORKSPACE/$ROOT")"; echo "MANIFEST restored $(manifest "$R/out/$ROOT")"; sudo rm -rf "$R"
save() { # config temperature round
  IFS=: read -r name dir envs <<<"$1"
  [ $2 = cold ] && { sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'; }
  env $envs /usr/bin/time -f "TIME save-$2 $name $3 wall=%e user=%U sys=%S rssKB=%M" bun "$RUNNER_TEMP/$dir/bench/worker.ts" --mode save-http --workspace "$GITHUB_WORKSPACE" --archive "$RUNNER_TEMP/x" --root "$ROOT" >/dev/null
  echo "METRIC save-$2 $name $3 $(tail -1 "$FAST_CACHE_METRICS_FILE")"
}
save "${CFG[0]}" warm 0
for i in 1 2 3 4 5; do for ((j=0;j<n;j++)); do save "${CFG[$(( (i+j)%n ))]}" warm $i; done; done
for i in 1 2 3; do for ((j=0;j<n;j++)); do save "${CFG[$(( (i+j)%n ))]}" cold $i; done; done
