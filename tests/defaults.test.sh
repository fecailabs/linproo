#!/usr/bin/env bash
REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_DIR/tests/helpers.sh"

unset LP_ROOT LP_PROC LP_PATH_OVERRIDE LP_KERNEL_OVERRIDE LP_SHADOW
. "$REPO_DIR/lib/common.sh"

assert_equals "/" "$(lp_resolve_root)" "default root resolves to /"
assert_equals "/proc" "$(lp_resolve_proc)" "default proc resolves to /proc"
assert_equals "$PATH" "$(lp_resolve_path)" "default path resolves to environment PATH"
assert_equals "" "$(lp_resolve_kernel)" "default kernel override is empty"
assert_equals "" "$(lp_resolve_shadow)" "default shadow override is empty"

LP_ROOT=/tmp/fakeroot
assert_equals "/tmp/fakeroot" "$(lp_resolve_root)" "root override honoured"

LP_ROOT=/tmp/otherroot
LP_PROC=/tmp/fakeproc
assert_equals "/tmp/otherroot" "$(lp_resolve_root)" "second root override honoured"
assert_equals "/tmp/fakeproc" "$(lp_resolve_proc)" "proc override honoured"

LP_PATH_OVERRIDE=/a:/b
assert_equals "/a:/b" "$(lp_resolve_path)" "path override honoured"

LP_KERNEL_OVERRIDE=6.12.8
assert_equals "6.12.8" "$(lp_resolve_kernel)" "kernel override honoured"

LP_SHADOW=/tmp/fakeshadow
assert_equals "/tmp/fakeshadow" "$(lp_resolve_shadow)" "shadow override honoured"

assert_equals "3" "$(lp_sev_rank high)" "high ranks above medium and low"
assert_equals "2" "$(lp_sev_rank medium)" "medium ranks above low"
assert_equals "1" "$(lp_sev_rank low)" "low ranks lowest"
assert_equals "0" "$(lp_sev_rank bogus)" "unknown severity ranks zero"

finish_tests
