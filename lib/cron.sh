#!/usr/bin/env bash

LP_CRON_FILE=""

lp_cron_check_line() {
	local user=$1 cmd=$2
	local file=$LP_CRON_FILE
	local -a tokens=()
	local tok resolved dir mode first seen=""
	read -r -a tokens <<< "$cmd"
	first=${tokens[0]:-}
	for tok in "${tokens[@]}"; do
		case $tok in
			*\**|*\?*)
				lp_emit HIGH cron "Unquoted wildcard in cron command" "file=$file user=$user token=$tok cmd=$cmd"
				;;
		esac
		[[ "$tok" == /* ]] || continue
		[[ "$seen" == *" $tok "* ]] && continue
		seen+=" $tok "
		resolved=$(lp_under_root "$tok")
		if [ ! -e "$resolved" ]; then
			lp_note cron "Cron command target does not exist" "file=$file user=$user path=$tok"
		fi
		dir=$(dirname -- "$resolved")
		if [ -d "$dir" ] && lp_worldwritable "$dir"; then
			mode=$(lp_mode_of "$dir")
			lp_emit HIGH cron "Cron command lives in a world-writable directory" "file=$file user=$user path=$tok dir=$dir mode=$mode"
		fi
		if [ -f "$resolved" ] && lp_worldwritable "$resolved"; then
			mode=$(lp_mode_of "$resolved")
			lp_emit HIGH cron "Cron script is world-writable" "file=$file user=$user path=$tok mode=$mode"
		fi
	done
	if [ -n "$first" ] && [[ "$first" != /* ]]; then
		lp_emit MEDIUM cron "Cron command uses a relative path" "file=$file user=$user cmd=$cmd"
	fi
}

lp_cron_scan_file() {
	local file=$1 line user cmd
	local -a fields=()
	while IFS= read -r line || [ -n "$line" ]; do
		line=${line%$'\r'}
		line=$(lp_trim "$line")
		[ -z "$line" ] && continue
		[[ "$line" == \#* ]] && continue
		[[ "$line" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]] && continue
		user=""
		cmd=""
		read -r -a fields <<< "$line"
		if [[ "$line" == @* ]]; then
			user=${fields[1]:-}
			cmd=${fields[*]:2}
		else
			user=${fields[5]:-}
			cmd=${fields[*]:6}
		fi
		cmd=$(lp_trim "$cmd")
		[ -z "$cmd" ] && continue
		LP_CRON_FILE=$file
		lp_cron_check_line "$user" "$cmd"
	done < "$file"
}

lp_scan_cron() {
	local root crontab crond f
	root=$(lp_resolve_root)
	crontab=$(lp_join_root /etc/crontab)
	crond=$(lp_join_root /etc/cron.d)
	local -a files=()
	if [ -f "$crontab" ]; then
		files+=("$crontab")
	fi
	if [ -d "$crond" ]; then
		while IFS= read -r f; do
			files+=("$f")
		done < <(find "$crond" -maxdepth 1 -type f -print 2>/dev/null | sort)
	fi
	if [ ${#files[@]} -eq 0 ]; then
		lp_note cron "No cron configuration files found" "root=$root"
		return 0
	fi
	for f in "${files[@]}"; do
		lp_cron_scan_file "$f"
	done
}
