#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

count_sev() {
	local text=$1 sev=$2
	printf '%s\n' "$text" | grep -Ec "^${sev}\\|"
}

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT
mkdir -p "$fx/usr/bin" "$fx/etc/cron.d" "$fx/var/tmp"

printf '#!/bin/sh\nexit 0\n' > "$fx/usr/bin/eviltool"
chmod 4755 "$fx/usr/bin/eviltool"
printf '0 3 * * * root relativejob\n' > "$fx/etc/cron.d/extra"
printf 'x' > "$fx/var/tmp/scratch"
chmod 666 "$fx/var/tmp/scratch"

high=$("$LINPROO" all --root "$fx" --kernel 6.12.8 --severity high 2>/dev/null)
assert_equals 0 "$(count_sev "$high" LOW)" "high filter excludes low findings"
assert_equals 0 "$(count_sev "$high" MEDIUM)" "high filter excludes medium findings"
assert_contains "$high" "HIGH|suid|Non-allowlisted setuid binary|path=$fx/usr/bin/eviltool" "high filter keeps high suid finding"

medium=$("$LINPROO" all --root "$fx" --kernel 6.12.8 --severity medium 2>/dev/null)
assert_equals 0 "$(count_sev "$medium" LOW)" "medium filter excludes low findings"
assert_contains "$medium" "MEDIUM|cron|Cron command uses a relative path" "medium filter keeps medium cron finding"
assert_equals 1 "$(count_sev "$medium" 'HIGH\|suid')" "medium filter keeps high suid finding"

allout=$("$LINPROO" all --root "$fx" --kernel 6.12.8 2>/dev/null)
assert_contains "$allout" "LOW|worldwrite|World-writable file|path=$fx/var/tmp/scratch" "default severity keeps low worldwrite finding"
assert_equals 1 "$(count_sev "$allout" 'HIGH\|suid')" "default severity keeps high suid finding"

"$LINPROO" all --root "$fx" --kernel 6.12.8 --severity high --json 2>/dev/null | jq -e '[.findings[] | select(.severity != "HIGH")] | length == 0' >/dev/null
assert_equals 0 $? "json respects severity filter"

strictout=$("$LINPROO" all --root "$fx" --kernel 6.12.8 --severity HIGH 2>/dev/null)
assert_contains "$strictout" "HIGH|suid|Non-allowlisted setuid binary" "uppercase severity value accepted"

"$LINPROO" all --root "$fx" --severity extreme >/dev/null 2>&1
assert_equals 2 $? "unknown severity value rejected"

finish_tests
