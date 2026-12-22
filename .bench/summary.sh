#!/usr/bin/env bash
{
echo "| phase | seconds |"; echo "|---|---|"
awk '/^start-/{s[substr($1,7)]=$2} /^end-/{k=substr($1,5); printf "| %s | %.1f |\n", k, $2-s[k]}' /tmp/marks.txt
} | tee -a "$GITHUB_STEP_SUMMARY"
