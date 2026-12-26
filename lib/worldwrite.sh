#!/usr/bin/env bash

lp_scan_worldwrite() {
	local root f mode count=0
	root=$(lp_resolve_root)
	local -a prune=()
	mapfile -d '' -t prune < <(lp_prune_args)
	while IFS= read -r -d '' f; do
		mode=$(lp_mode_of "$f")
		case $f in
			"$root"/etc/*|"$root"/usr/*)
				lp_emit HIGH worldwrite "World-writable file in a system path" "path=$f mode=$mode"
				;;
			*)
				lp_note worldwrite "World-writable file" "path=$f mode=$mode"
				;;
		esac
		count=$((count + 1))
	done < <(find "$root" "${prune[@]}" -type f -perm -0002 ! -type l -print0 2>/dev/null | sort -z)
	if [ "$count" -eq 0 ]; then
		lp_note worldwrite "No world-writable files found" "root=$root"
	fi
}
