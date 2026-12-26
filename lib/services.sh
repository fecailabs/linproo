#!/usr/bin/env bash

lp_scan_services() {
	local root passwd u i count nologin_count locked_count
	root=$(lp_resolve_root)
	passwd="$root/etc/passwd"
	if [ ! -r "$passwd" ]; then
		lp_note services "passwd file is not readable" "path=$passwd"
	else
		local -a uid0=()
		mapfile -t uid0 < <(awk -F: '$3 == 0 {print $1}' "$passwd" | sort)
		i=0
		for u in "${uid0[@]}"; do
			i=$((i + 1))
			if [ "$i" -gt 1 ]; then
				lp_emit HIGH services "Duplicate UID 0 account" "user=$u uid=0 file=$passwd"
			fi
		done
		if [ "$i" -eq 0 ]; then
			lp_note services "No UID 0 accounts found" "path=$passwd"
		fi
		nologin_count=$(awk -F: '$7 ~ /(nologin|false)$/ {c += 1} END {print c + 0}' "$passwd")
		lp_note services "Accounts with a disabled login shell" "count=$nologin_count path=$passwd"
	fi
	local shadow
	shadow=$(lp_resolve_shadow)
	if [ -n "$shadow" ]; then
		if [ ! -r "$shadow" ]; then
			lp_note services "shadow file is not readable" "path=$shadow"
		else
			local -a empties=()
			mapfile -t empties < <(awk -F: 'length($2) == 0 {print $1}' "$shadow" | sort)
			count=0
			for u in "${empties[@]}"; do
				lp_emit HIGH services "Account with an empty password hash" "user=$u file=$shadow"
				count=$((count + 1))
			done
			if [ "$count" -eq 0 ]; then
				lp_note services "No accounts with an empty password hash" "file=$shadow"
			fi
			locked_count=$(awk -F: '$2 ~ /^[!*]/ {c += 1} END {print c + 0}' "$shadow")
			lp_note services "Locked password entries" "count=$locked_count file=$shadow"
		fi
	fi
}
