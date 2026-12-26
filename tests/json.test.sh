#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT
mkdir -p "$fx/usr/bin" "$fx/etc/cron.d" "$fx/var/tmp"

printf '#!/bin/sh\nexit 0\n' > "$fx/usr/bin/eviltool"
chmod 4755 "$fx/usr/bin/eviltool"
printf '0 3 * * * root relativejob\n' > "$fx/etc/cron.d/extra"
printf 'x' > "$fx/var/tmp/scratch"
chmod 666 "$fx/var/tmp/scratch"

doc=$("$LINPROO" all --root "$fx" --json 2>/dev/null)

printf '%s\n' "$doc" | jq -e '.tool == "linproo" and .version == "0.1.0"' >/dev/null
assert_equals 0 $? "json document identifies tool and version"

printf '%s\n' "$doc" | jq -e '.mode == "all"' >/dev/null
assert_equals 0 $? "json document reports mode all"

printf '%s\n' "$doc" | jq -e --arg r "$fx" '.root == $r' >/dev/null
assert_equals 0 $? "json document reports scan root"

printf '%s\n' "$doc" | jq -e '.finding_count == (.findings | length)' >/dev/null
assert_equals 0 $? "finding count matches findings array"

printf '%s\n' "$doc" | jq -e 'all(.findings[]; .severity == "HIGH" or .severity == "MEDIUM" or .severity == "LOW")' >/dev/null
assert_equals 0 $? "all severities are from the fixed set"

printf '%s\n' "$doc" | jq -e '[.findings[].section] | all(. == "suid" or . == "cron" or . == "path" or . == "caps" or . == "services" or . == "kernel" or . == "worldwrite")' >/dev/null
assert_equals 0 $? "all sections are from the fixed set"

printf '%s\n' "$doc" | jq -e 'any(.findings[]; .section == "suid" and .severity == "HIGH" and (.evidence | contains("eviltool")))' >/dev/null
assert_equals 0 $? "planted suid finding present in json"

multi=$("$LINPROO" suid kernel --root "$fx" --json 2>/dev/null)
printf '%s\n' "$multi" | jq -e '.mode == "suid,kernel"' >/dev/null
assert_equals 0 $? "multi-mode label joined in json"

empty=$(mktemp -d)
filtered=$("$LINPROO" all --root "$empty" --severity high --json 2>/dev/null)
printf '%s\n' "$filtered" | jq -e '.findings == [] and .finding_count == 0' >/dev/null
assert_equals 0 $? "high filter over clean fixture yields empty json findings"
rm -rf "$empty"

textout=$("$LINPROO" suid --root "$fx" 2>/dev/null)
assert_not_contains "$textout" '"findings"' "text mode does not emit json"

finish_tests
