#!/usr/bin/env bash

LP_ROOT=""
LP_PROC=""
LP_PATH_OVERRIDE=""
LP_KERNEL_OVERRIDE=""
LP_SHADOW=""
LP_ROOT_OWNER=""

lp_resolve_root() {
	printf '%s\n' "${LP_ROOT:-/}"
}

lp_resolve_proc() {
	printf '%s\n' "${LP_PROC:-/proc}"
}

lp_resolve_path() {
	printf '%s\n' "${LP_PATH_OVERRIDE:-$PATH}"
}

lp_resolve_kernel() {
	printf '%s\n' "$LP_KERNEL_OVERRIDE"
}

lp_resolve_shadow() {
	printf '%s\n' "$LP_SHADOW"
}

lp_sev_rank() {
	case ${1,,} in
		low) printf '1\n' ;;
		medium) printf '2\n' ;;
		high) printf '3\n' ;;
		*) printf '0\n' ;;
	esac
}

lp_init_root_owner() {
	LP_ROOT_OWNER=$(stat -L -c '%U' "$(lp_resolve_root)" 2>/dev/null || printf 'root')
}

lp_root_owner() {
	printf '%s\n' "${LP_ROOT_OWNER:-}"
}

lp_owner_of() {
	stat -L -c '%U' "$1" 2>/dev/null || printf 'unknown'
}

lp_group_of() {
	stat -L -c '%G' "$1" 2>/dev/null || printf 'unknown'
}

lp_mode_of() {
	stat -L -c '%a (%A)' "$1" 2>/dev/null || printf 'unknown'
}

lp_worldwritable() {
	local mode last
	mode=$(stat -L -c '%a' "$1" 2>/dev/null) || return 1
	last=${mode: -1}
	case $last in
		2|3|6|7) return 0 ;;
		*) return 1 ;;
	esac
}

lp_trim() {
	local s=$1
	s=${s#"${s%%[![:space:]]*}"}
	s=${s%"${s##*[![:space:]]}"}
	printf '%s\n' "$s"
}

lp_under_root() {
	local p=$1 root
	root=$(lp_resolve_root)
	if [ -e "$p" ]; then
		printf '%s\n' "$p"
		return 0
	fi
	if [ "$root" != "/" ]; then
		printf '%s\n' "$root$p"
	else
		printf '%s\n' "$p"
	fi
}

lp_join_root() {
	local rel=$1 root
	root=$(lp_resolve_root)
	if [ "$root" = "/" ]; then
		printf '%s\n' "$rel"
	else
		printf '%s\n' "$root$rel"
	fi
}

lp_prune_args() {
	local proc
	proc=$(lp_resolve_proc)
	printf '%s\0' "(" -path "$proc" \
		-o -path "$(lp_join_root /sys)" \
		-o -path "$(lp_join_root /dev)" \
		-o -path "$(lp_join_root /run)" ")" -prune -o
}
