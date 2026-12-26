#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT
mkdir -p "$fx/etc/cron.d" "$fx/opt/writable" "$fx/usr/local/bin"
chmod 777 "$fx/opt/writable"

cat > "$fx/etc/crontab" <<'EOF'
SHELL=/bin/sh
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin
# nightly maintenance
0 1 * * * root /opt/writable/job.sh
30 2 * * * root /usr/local/bin/backup /var/backups *
EOF

printf '0 3 * * * root relativejob\n' > "$fx/etc/cron.d/extra"
printf '0 4 * * * root /usr/local/bin/cleanjob\n' > "$fx/etc/cron.d/clean"
printf '@reboot root /usr/local/bin/bootjob\n' > "$fx/etc/cron.d/boot"

out=$("$LINPROO" cron --root "$fx" 2>/dev/null)

assert_contains "$out" "HIGH|cron|Cron command lives in a world-writable directory|file=$fx/etc/crontab" "entry in world-writable dir flagged high"
assert_count "$out" "HIGH|cron|Unquoted wildcard in cron command" 1 "wildcard entry flagged high once"
assert_contains "$out" "MEDIUM|cron|Cron command uses a relative path|file=$fx/etc/cron.d/extra" "relative command flagged medium"
assert_count "$out" "HIGH|cron|" 2 "exactly two high cron findings"

highlines=$(printf '%s\n' "$out" | grep '^HIGH|')
assert_count "$highlines" "cleanjob" 0 "clean cron entry not flagged high"
assert_count "$highlines" "bootjob" 0 "at-reboot entry with clean path not flagged high"

"$LINPROO" cron --root "$fx" --json 2>/dev/null | jq -e '[.findings[] | select(.severity != "LOW")] | length == 3' >/dev/null
assert_equals 0 $? "json cron findings validated with jq"

empty=$(mktemp -d)
emptyout=$("$LINPROO" cron --root "$empty" 2>/dev/null)
assert_contains "$emptyout" "LOW|cron|No cron configuration files found|root=$empty" "empty tree yields low note"
rm -rf "$empty"

finish_tests
