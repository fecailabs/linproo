#!/usr/bin/env bash

TEST_NAME=$(basename "$0")
ASSERT_PASS=0
ASSERT_FAIL=0

assert_equals() {
	local expected=$1 actual=$2 label=${3:-equals}
	if [ "$expected" = "$actual" ]; then
		ASSERT_PASS=$((ASSERT_PASS + 1))
	else
		ASSERT_FAIL=$((ASSERT_FAIL + 1))
		printf 'FAIL %s: expected [%s] actual [%s]\n' "$label" "$expected" "$actual" >&2
	fi
}

assert_contains() {
	local haystack=$1 needle=$2 label=${3:-contains}
	if printf '%s\n' "$haystack" | grep -qF -- "$needle"; then
		ASSERT_PASS=$((ASSERT_PASS + 1))
	else
		ASSERT_FAIL=$((ASSERT_FAIL + 1))
		printf 'FAIL %s: missing [%s]\n' "$label" "$needle" >&2
	fi
}

assert_not_contains() {
	local haystack=$1 needle=$2 label=${3:-not-contains}
	if printf '%s\n' "$haystack" | grep -qF -- "$needle"; then
		ASSERT_FAIL=$((ASSERT_FAIL + 1))
		printf 'FAIL %s: unexpectedly present [%s]\n' "$label" "$needle" >&2
	else
		ASSERT_PASS=$((ASSERT_PASS + 1))
	fi
}

assert_count() {
	local haystack=$1 needle=$2 expected=$3 label=${4:-count}
	local actual
	actual=$(printf '%s\n' "$haystack" | grep -cF -- "$needle")
	assert_equals "$expected" "$actual" "$label"
}

finish_tests() {
	printf '%s: pass=%d fail=%d\n' "$TEST_NAME" "$ASSERT_PASS" "$ASSERT_FAIL"
	if [ "$ASSERT_FAIL" -gt 0 ]; then
		exit 1
	fi
	exit 0
}
