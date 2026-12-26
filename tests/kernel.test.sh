#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

out=$("$LINPROO" kernel --kernel "3.10.0-1160.el7" 2>/dev/null)
assert_contains "$out" "HIGH|kernel|Kernel family assessment|version=3.10.0-1160.el7 source=override" "3.x kernel flagged high"

out=$("$LINPROO" kernel --kernel "4.19.90" 2>/dev/null)
assert_contains "$out" "HIGH|kernel|Kernel family assessment|version=4.19.90 source=override" "4.x kernel flagged high"

out=$("$LINPROO" kernel --kernel "5.15.0-84-generic" 2>/dev/null)
assert_contains "$out" "MEDIUM|kernel|Kernel family assessment|version=5.15.0-84-generic source=override" "5.x kernel flagged medium"

out=$("$LINPROO" kernel --kernel "6.12.8-arch1-1" 2>/dev/null)
assert_contains "$out" "LOW|kernel|Kernel family assessment|version=6.12.8-arch1-1 source=override" "6.x kernel flagged low"

out=$("$LINPROO" kernel --kernel "not-a-version" 2>/dev/null)
assert_contains "$out" "LOW|kernel|Kernel family assessment|version=not-a-version source=override" "unparseable version yields low note"

filtered=$("$LINPROO" kernel --kernel "6.12.8-arch1-1" --severity medium 2>/dev/null)
assert_equals "" "$filtered" "severity medium excludes low kernel finding"

kept=$("$LINPROO" kernel --kernel "3.10.0-1160.el7" --severity high 2>/dev/null)
assert_count "$kept" "HIGH|kernel|" 1 "severity high keeps high kernel finding"

unameout=$("$LINPROO" kernel --proc /nonexistent-proc-xyz 2>/dev/null)
assert_contains "$unameout" "source=uname" "kernel falls back to uname when proc missing"

unitout=$(
	(
		. "$REPO_DIR/lib/kernel.sh"
		lp_kernel_family "2.6.32"
		lp_kernel_family "7.0.0"
		lp_kernel_family "garbage"
	)
)
mapfile -t rows <<< "$unitout"
assert_equals "HIGH" "${rows[0]%%|*}" "2.x classified high"
assert_equals "MEDIUM" "${rows[1]%%|*}" "7.x classified medium"
assert_equals "LOW" "${rows[2]%%|*}" "garbage classified low"

"$LINPROO" kernel --kernel "5.15.0-84-generic" --json 2>/dev/null | jq -e '.findings[0].severity == "MEDIUM" and .findings[0].section == "kernel"' >/dev/null
assert_equals 0 $? "json kernel finding validated with jq"

finish_tests
