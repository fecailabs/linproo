#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

out=$("$LINPROO" --version)
assert_equals "linproo 0.1.0" "$out" "version output"

"$LINPROO" --help >/dev/null 2>&1
assert_equals 0 $? "help exits 0"

helpout=$("$LINPROO" --help 2>&1)
assert_contains "$helpout" "Usage:" "help shows usage"
assert_contains "$helpout" "--root DIR" "help documents --root"
assert_contains "$helpout" "--proc DIR" "help documents --proc"
assert_contains "$helpout" "--json" "help documents --json"
assert_contains "$helpout" "--severity L" "help documents --severity"
assert_contains "$helpout" "SEVERITY|SECTION|TITLE|EVIDENCE" "help documents finding format"

"$LINPROO" nosuchmode >/dev/null 2>&1
assert_equals 2 $? "unknown mode exits 2"

"$LINPROO" --severity bogus >/dev/null 2>&1
assert_equals 2 $? "invalid severity exits 2"

"$LINPROO" suid --root /nonexistent-root-xyz >/dev/null 2>&1
assert_equals 2 $? "missing root directory exits 2"

"$LINPROO" --root >/dev/null 2>&1
assert_equals 2 $? "option missing argument exits 2"

"$LINPROO" services --shadow /nonexistent-shadow-xyz >/dev/null 2>&1
assert_equals 2 $? "unreadable shadow file exits 2"

"$LINPROO" >/dev/null 2>&1
assert_equals 2 $? "no mode exits 2"

"$LINPROO" 2>&1 >/dev/null | grep -q "Usage:"
assert_equals 0 $? "usage goes to stderr when no mode given"

finish_tests
