#!/usr/bin/env bash
# content + mode + size + symlink manifest of all given roots
for r in "$@"; do (cd "$r" && find . -type f -print0 | sort -z | xargs -0 sha256sum; find . -type f -printf '%p %m %s\n' | sort; find . -type l -printf '%p -> %l\n' | sort); done | sha256sum
