#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT
mkdir "$fx/clean"
chmod 755 "$fx/clean"
mkdir "$fx/writable"
chmod 777 "$fx/writable"

out=$("$LINPROO" path --root "$fx" --path "$fx/clean:$fx/writable:.:relativedir" 2>/dev/null)

assert_contains "$out" "HIGH|path|World-writable directory in PATH|entry=$fx/writable" "planted writable PATH dir flagged high"
assert_contains "$out" "HIGH|path|Current directory in PATH|entry=." "dot entry flagged high"
assert_contains "$out" "MEDIUM|path|Relative directory in PATH|entry=relativedir" "relative entry flagged medium"
assert_count "$out" "$fx/clean" 0 "clean dir fully ignored"

colonout=$("$LINPROO" path --root "$fx" --path "$fx/clean:" 2>/dev/null)
assert_contains "$colonout" "HIGH|path|Empty PATH entry resolves to the current directory|position=2" "trailing empty entry flagged high"

unitout=$(
	(
		. "$REPO_DIR/lib/common.sh"
		. "$REPO_DIR/lib/output.sh"
		. "$REPO_DIR/lib/pathwalk.sh"
		LP_ROOT=$fx
		LP_ROOT_OWNER=root
		LP_PATH_OVERRIDE=$fx/clean
		lp_scan_path
	)
)
assert_contains "$unitout" "HIGH|path|PATH entry owned by non-root account|entry=$fx/clean owner=$(id -un) expected=root" "non-root owned entry flagged in unit mode"

"$LINPROO" path --root "$fx" --path "$fx/clean:$fx/writable:.:relativedir" --json 2>/dev/null | jq -e '[.findings[] | select(.severity == "HIGH")] | length == 2' >/dev/null
assert_equals 0 $? "json path findings validated with jq"

finish_tests
