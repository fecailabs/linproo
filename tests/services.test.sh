#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"
LINPROO="$REPO_DIR/bin/linproo"

fx=$(mktemp -d)
trap 'rm -rf "$fx"' EXIT
mkdir -p "$fx/etc"

cat > "$fx/etc/passwd" <<'EOF'
root:x:0:0:root:/root:/bin/bash
toor:x:0:0:backdoor:/root:/bin/sh
daemon:x:1:1:daemon:/usr/sbin:/bin/false
svc:x:2:2:svc:/var/empty:/sbin/nologin
EOF

cat > "$fx/etc/shadow" <<'EOF'
root:$6$rounds$abcdef:0:0:99999:7:::
user2::1:1::/home/user2:/bin/sh
locked:!:1:1::/home/locked:/bin/sh
EOF

out=$("$LINPROO" services --root "$fx" 2>/dev/null)

assert_contains "$out" "HIGH|services|Duplicate UID 0 account|user=toor uid=0 file=$fx/etc/passwd" "duplicate uid 0 account flagged high"
assert_count "$out" "HIGH|services|Duplicate UID 0 account" 1 "exactly one duplicate uid 0 finding"
assert_contains "$out" "LOW|services|Accounts with a disabled login shell|count=2 path=$fx/etc/passwd" "disabled shell accounts counted low"
assert_count "$out" "HIGH|services|" 1 "no high findings without shadow"

shadowout=$("$LINPROO" services --root "$fx" --shadow "$fx/etc/shadow" 2>/dev/null)
assert_contains "$shadowout" "HIGH|services|Account with an empty password hash|user=user2 file=$fx/etc/shadow" "empty password hash flagged high"
assert_contains "$shadowout" "LOW|services|Locked password entries|count=1 file=$fx/etc/shadow" "locked entries counted low"
assert_count "$shadowout" "HIGH|services|" 2 "two high findings with shadow"

printf 'root:abcdef123456:0:0::/root:/bin/sh\n' > "$fx/etc/shadow2"
cleanout=$("$LINPROO" services --root "$fx" --shadow "$fx/etc/shadow2" 2>/dev/null)
assert_contains "$cleanout" "LOW|services|No accounts with an empty password hash|file=$fx/etc/shadow2" "clean shadow yields low note"
assert_count "$cleanout" "HIGH|services|Account with an empty" 0 "clean shadow yields no empty hash findings"

emptyfx=$(mktemp -d)
emptyout=$("$LINPROO" services --root "$emptyfx" 2>/dev/null)
assert_contains "$emptyout" "LOW|services|passwd file is not readable|path=$emptyfx/etc/passwd" "missing passwd yields low note"
rm -rf "$emptyfx"

"$LINPROO" services --root "$fx" --shadow "$fx/etc/shadow" --json 2>/dev/null | jq -e '[.findings[] | select(.severity == "HIGH")] | length == 2' >/dev/null
assert_equals 0 $? "json services findings validated with jq"

finish_tests
