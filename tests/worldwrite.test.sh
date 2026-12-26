#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT
mkdir -p "$fx/etc" "$fx/usr/share/doc" "$fx/var/tmp" "$fx/proc/kcore" "$fx/sys/firmware"

printf 'x' > "$fx/etc/motd"
chmod 666 "$fx/etc/motd"
printf 'x' > "$fx/usr/share/doc/readme"
chmod 666 "$fx/usr/share/doc/readme"
printf 'x' > "$fx/var/tmp/scratch"
chmod 666 "$fx/var/tmp/scratch"
printf 'x' > "$fx/proc/planted"
chmod 666 "$fx/proc/planted"
printf 'x' > "$fx/sys/planted"
chmod 666 "$fx/sys/planted"

out=$("$LINPROO" worldwrite --root "$fx" --proc "$fx/proc" 2>/dev/null)

assert_contains "$out" "HIGH|worldwrite|World-writable file in a system path|path=$fx/etc/motd" "writable file under etc flagged high"
assert_contains "$out" "HIGH|worldwrite|World-writable file in a system path|path=$fx/usr/share/doc/readme" "writable file under usr flagged high"
assert_contains "$out" "LOW|worldwrite|World-writable file|path=$fx/var/tmp/scratch" "writable file outside system paths noted low"
assert_count "$out" "HIGH|worldwrite|" 2 "exactly two high worldwrite findings"
assert_count "$out" "$fx/proc/planted" 0 "proc tree excluded via proc override"
assert_count "$out" "$fx/sys/planted" 0 "sys tree excluded"

"$LINPROO" worldwrite --root "$fx" --proc "$fx/proc" --json 2>/dev/null | jq -e '[.findings[] | select(.severity == "HIGH")] | length == 2' >/dev/null
assert_equals 0 $? "json worldwrite findings validated with jq"

empty=$(mktemp -d)
emptyout=$("$LINPROO" worldwrite --root "$empty" 2>/dev/null)
assert_contains "$emptyout" "LOW|worldwrite|No world-writable files found|root=$empty" "clean tree yields low note"
assert_count "$emptyout" "|HIGH|" 0 "clean tree yields no high findings"
rm -rf "$empty"

finish_tests
