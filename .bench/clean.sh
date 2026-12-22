#!/usr/bin/env bash
for r in "$@"; do sudo rm -rf "$r"/* "$r"/.[!.]* 2>/dev/null || true; done
sync; sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'
