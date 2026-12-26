#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT
mkdir -p "$fx/usr/bin" "$fx/bin"

printf '#!/bin/sh\nexit 0\n' > "$fx/usr/bin/eviltool"
chmod 4755 "$fx/usr/bin/eviltool"

printf '#!/bin/sh\nexit 0\n' > "$fx/usr/bin/passwd"
chmod 4755 "$fx/usr/bin/passwd"

printf '#!/bin/sh\nexit 0\n' > "$fx/usr/bin/sudo"
chmod 4755 "$fx/usr/bin/sudo"

printf '#!/bin/sh\nexit 0\n' > "$fx/bin/sgtool"
chmod 2755 "$fx/bin/sgtool"

out=$("$LINPROO" suid --root "$fx" 2>/dev/null)

assert_contains "$out" "HIGH|suid|Non-allowlisted setuid binary|path=$fx/usr/bin/eviltool" "planted suid file flagged high"
assert_contains "$out" "MEDIUM|suid|Non-allowlisted setgid binary|path=$fx/bin/sgtool" "planted sgid file flagged medium"
assert_count "$out" "HIGH|suid|" 1 "exactly one high suid finding"
assert_count "$out" "$fx/usr/bin/passwd" 0 "allowlisted passwd ignored"
assert_count "$out" "$fx/usr/bin/sudo" 0 "allowlisted sudo ignored"
assert_count "$out" "|LOW|" 0 "no low notes when findings exist"

"$LINPROO" suid --root "$fx" --json 2>/dev/null | jq -e '.findings | length == 2' >/dev/null
assert_equals 0 $? "json findings validated with jq"

clean=$(mktemp -d)
cleanout=$("$LINPROO" suid --root "$clean" 2>/dev/null)
assert_contains "$cleanout" "LOW|suid|No non-allowlisted SUID or SGID binaries found|root=$clean" "clean tree yields low note"
assert_count "$cleanout" "|HIGH|" 0 "clean tree yields no high findings"
rm -rf "$clean"

finish_tests
