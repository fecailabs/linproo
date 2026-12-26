#!/usr/bin/env bash

LP_CAPS_DANGEROUS="cap_sys_admin cap_sys_ptrace cap_sys_module cap_sys_rawio cap_dac_override cap_dac_read_search cap_setuid cap_setgid cap_net_admin cap_sys_boot cap_sys_time"

lp_caps_classify() {
	local caps=$1 name
	name=${caps%%[[:space:]]*}
	name=${name%%=*}
	name=${name%%+*}
	case " $LP_CAPS_DANGEROUS " in
		*" $name "*)
			printf 'MEDIUM\n'
			;;
		*)
			printf 'LOW\n'
			;;
	esac
}

lp_scan_caps() {
	local root line f caps sev count=0
	root=$(lp_resolve_root)
	if ! command -v getcap >/dev/null 2>&1; then
		lp_note caps "getcap is not available, capability scan skipped" "root=$root"
		return 0
	fi
	while IFS= read -r line; do
		[ -z "$line" ] && continue
		f=${line%%[[:space:]]*}
		f=${f%:}
		caps=${line#"$f"}
		caps=${caps#:}
		caps=$(lp_trim "$caps")
		[ -z "$caps" ] && continue
		sev=$(lp_caps_classify "$caps")
		case $sev in
			MEDIUM)
				lp_emit MEDIUM caps "File capability grants privileged operations" "path=$f caps=$caps"
				;;
			*)
				lp_note caps "File capability present" "path=$f caps=$caps"
				;;
		esac
		count=$((count + 1))
	done < <(getcap -r "$root" 2>/dev/null | sort)
	if [ "$count" -eq 0 ]; then
		lp_note caps "No file capabilities found" "root=$root"
	fi
}
