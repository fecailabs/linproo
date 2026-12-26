#!/usr/bin/env bash

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
total=0
failed=0
for file in "$SCRIPT_DIR"/*.test.sh; do
	[ -e "$file" ] || continue
	name=$(basename "$file")
	total=$((total + 1))
	if bash "$file"; then
		printf 'PASS %s\n' "$name"
	else
		printf 'FAIL %s\n' "$name"
		failed=$((failed + 1))
	fi
done
printf 'runtests: %d/%d test files passed\n' "$((total - failed))" "$total"
if [ "$failed" -gt 0 ]; then
	exit 1
fi
exit 0
