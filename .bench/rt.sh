#!/usr/bin/env bash
set -euo pipefail
ROOT="$1"; R="$RUNNER_TEMP/r"; mkdir -p "$R"
m() { (cd "$1" && find . -type f -print0 | sort -z | xargs -0 sha256sum; find . ! -type d -printf '%p %y %m %s %l\n' | sort) | sha256sum; }
bun "$RUNNER_TEMP/H/bench/worker.ts" --mode save-ours --workspace "$GITHUB_WORKSPACE" --archive "$RUNNER_TEMP/rt.zst" --root "$ROOT"
bun "$RUNNER_TEMP/H/bench/worker.ts" --mode restore-ours --workspace "$R" --archive "$RUNNER_TEMP/rt.zst"
echo "MANIFEST source $(m "$GITHUB_WORKSPACE/$ROOT")"; echo "MANIFEST restored $(m "$R/out/$ROOT")"; sudo rm -rf "$R" "$RUNNER_TEMP/rt.zst"
