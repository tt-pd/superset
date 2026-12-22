#!/usr/bin/env bash
# usage: deep.sh <root relative to GITHUB_WORKSPACE>
set -euo pipefail
ROOT="$1"; FCA="$RUNNER_TEMP/fca"; A="$RUNNER_TEMP/a.zst"; R="$RUNNER_TEMP/r"; P="$RUNNER_TEMP/prof"
mkdir -p "$P"
W="$FCA/bench/worker.ts"
export FAST_CACHE_METRICS_FILE="$RUNNER_TEMP/metrics.jsonl"
clean() { sudo rm -rf "$R"; mkdir -p "$R"; sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'; }
last() { tail -1 "$FAST_CACHE_METRICS_FILE"; }
echo "bun $(bun --version) cpus $(nproc)"; du -sh "$ROOT"; find "$ROOT" | wc -l
bun "$W" --mode save-ours --workspace "$GITHUB_WORKSPACE" --archive "$A" --root "$ROOT"
ls -l "$A"
restore() { # label gcEvery round
  clean
  FAST_CACHE_GC_EVERY=$2 /usr/bin/time -f "TIME restore $1 $3 wall=%e user=%U sys=%S rssKB=%M" \
    bun --preload "$RUNNER_TEMP/gcstat.ts" "$W" --mode restore-ours --workspace "$R" --archive "$A" 2> "$RUNNER_TEMP/err" || { cat "$RUNNER_TEMP/err"; exit 1; }
  grep -E "^(TIME|GCSTAT)" "$RUNNER_TEMP/err" | tr '\n' ' '; echo; echo "METRIC restore $1 $3 $(last)"
}
V=(10000 0 2000 50000)
for i in $(seq 1 9); do
  for j in 0 1 2 3; do g=${V[$(( (i + j) % 4 ))]}; restore "gc$g" "$g" "$i"; done
done
echo "--- reference: zstd|tar, zstd only"
for i in 1 2 3; do
  clean; /usr/bin/time -f "TIME ref zstd-tar $i wall=%e user=%U sys=%S rssKB=%M" bash -c "zstd -dqc '$A' | tar -x -C '$R' 2>/dev/null || true"
  clean; /usr/bin/time -f "TIME ref zstd-null $i wall=%e user=%U sys=%S rssKB=%M" bash -c "zstd -dqc '$A' > /dev/null"
done
echo "--- save"
for i in $(seq 1 5); do
  sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'
  /usr/bin/time -f "TIME save http $i wall=%e user=%U sys=%S rssKB=%M" bun --preload "$RUNNER_TEMP/gcstat.ts" "$W" --mode save-http --workspace "$GITHUB_WORKSPACE" --archive "$A.unused" --root "$ROOT" > /dev/null
  echo "METRIC save http $i $(last)"
done
echo "--- profiles"
clean; bun --cpu-prof-md --cpu-prof-dir="$P/restore" "$W" --mode restore-ours --workspace "$R" --archive "$A"
sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'
bun --cpu-prof-md --cpu-prof-dir="$P/save" "$W" --mode save-http --workspace "$GITHUB_WORKSPACE" --archive "$A.unused" --root "$ROOT" >/dev/null
sudo apt-get install -y -qq strace >/dev/null
clean; strace -f -c -o "$P/restore.strace" bun "$W" --mode restore-ours --workspace "$R" --archive "$A"
strace -f -c -o "$P/save.strace" bun "$W" --mode save-http --workspace "$GITHUB_WORKSPACE" --archive "$A.unused" --root "$ROOT" >/dev/null
