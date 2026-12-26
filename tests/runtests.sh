#!/usr/bin/env bash
set -u
status=0
for file in "$(dirname "$0")"/*.test.sh; do
  [ -e "$file" ] || continue
  bash "$file" || status=1
done
exit $status
