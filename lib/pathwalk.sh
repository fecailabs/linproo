#!/usr/bin/env bash

lp_scan_path() {
	local entry owner rootowner mode i=0 rest raw
	local -a entries=()
	raw=$(lp_resolve_path)
	rest=$raw
	while [[ "$rest" == *:* ]]; do
		entries+=("${rest%%:*}")
		rest=${rest#*:}
	done
	entries+=("$rest")
	rootowner=$(lp_root_owner)
	[ -n "$rootowner" ] || rootowner=$(lp_owner_of "$(lp_resolve_root)")
	for entry in "${entries[@]}"; do
		i=$((i + 1))
		if [ -z "$entry" ]; then
			lp_emit HIGH path "Empty PATH entry resolves to the current directory" "position=$i"
			continue
		fi
		if [ "$entry" = "." ]; then
			lp_emit HIGH path "Current directory in PATH" "entry=. position=$i"
			continue
		fi
		if [[ "$entry" != /* ]]; then
			lp_emit MEDIUM path "Relative directory in PATH" "entry=$entry position=$i"
		fi
		if [ ! -d "$entry" ]; then
			lp_note path "PATH entry does not exist" "entry=$entry position=$i"
			continue
		fi
		if lp_worldwritable "$entry"; then
			mode=$(lp_mode_of "$entry")
			owner=$(lp_owner_of "$entry")
			lp_emit HIGH path "World-writable directory in PATH" "entry=$entry mode=$mode owner=$owner position=$i"
			continue
		fi
		owner=$(lp_owner_of "$entry")
		if [ "$owner" != "root" ] && [ "$owner" != "$rootowner" ]; then
			lp_emit HIGH path "PATH entry owned by non-root account" "entry=$entry owner=$owner expected=$rootowner position=$i"
		fi
	done
}
