#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT

out=$("$LINPROO" caps --root "$fx" 2>/dev/null)
assert_count "$out" "|HIGH|caps|" 0 "no high capability findings on clean fixture"
assert_count "$out" "|MEDIUM|caps|" 0 "no medium capability findings on clean fixture"
assert_contains "$out" "LOW|caps|" "clean fixture still yields a low note"

classifyout=$(
	(
		. "$REPO_DIR/lib/common.sh"
		. "$REPO_DIR/lib/caps.sh"
		printf '%s\n' "$(lp_caps_classify "cap_sys_admin+ep")"
		printf '%s\n' "$(lp_caps_classify "cap_sys_ptrace=ep")"
		printf '%s\n' "$(lp_caps_classify "cap_dac_override+ep")"
		printf '%s\n' "$(lp_caps_classify "cap_net_raw+ep")"
	)
)
mapfile -t classified <<< "$classifyout"
assert_equals "MEDIUM" "${classified[0]}" "cap_sys_admin classified medium"
assert_equals "MEDIUM" "${classified[1]}" "cap_sys_ptrace classified medium"
assert_equals "MEDIUM" "${classified[2]}" "cap_dac_override classified medium"
assert_equals "LOW" "${classified[3]}" "cap_net_raw classified low"

stripped=$(mktemp -d)
PATH="$stripped" "$LINPROO" caps --root "$fx" 2>/dev/null > "$stripped/out.txt"
assert_contains "$(cat "$stripped/out.txt")" "LOW|caps|getcap is not available, capability scan skipped" "missing getcap yields skip note"
assert_count "$(cat "$stripped/out.txt")" "|HIGH|" 0 "missing getcap yields no high findings"
rm -rf "$stripped"

"$LINPROO" caps --root "$fx" --json 2>/dev/null | jq -e '.mode == "caps" and (.findings | length >= 1)' >/dev/null
assert_equals 0 $? "json caps findings validated with jq"

finish_tests
