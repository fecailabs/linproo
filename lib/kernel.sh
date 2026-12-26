#!/usr/bin/env bash

lp_kernel_family() {
	local ver=$1 major base sev advice
	base=${ver%%-*}
	base=${base%%[[:space:]]*}
	major=${base%%.*}
	if [[ ! "$major" =~ ^[0-9]+$ ]]; then
		printf 'LOW|could not classify kernel version against known families\n'
		return 0
	fi
	case $major in
		0|1|2|3)
			sev=HIGH
			advice="pre-4.x series is end of life upstream; confirm vendor backports and review local privilege escalation history for this series"
			;;
		4)
			sev=HIGH
			advice="4.x series has reached end of life upstream; verify vendor long-term support status and patch level"
			;;
		5)
			sev=MEDIUM
			advice="5.x series is in the maintenance phase; confirm the running minor release is still vendor-supported"
			;;
		6)
			sev=LOW
			advice="6.x is the current upstream series; keep the minor release within vendor support windows"
			;;
		*)
			sev=MEDIUM
			advice="kernel series newer than the classification table; verify distribution support status"
			;;
	esac
	printf '%s|%s\n' "$sev" "$advice"
}

lp_scan_kernel() {
	local ver src out sev advice procrel
	ver=$(lp_resolve_kernel)
	src="override"
	if [ -z "$ver" ]; then
		procrel="$(lp_resolve_proc)/sys/kernel/osrelease"
		if [ -r "$procrel" ]; then
			ver=$(head -n 1 "$procrel" 2>/dev/null)
			src="proc"
		fi
	fi
	if [ -z "$ver" ]; then
		ver=$(uname -r 2>/dev/null)
		src="uname"
	fi
	if [ -z "$ver" ]; then
		lp_note kernel "Kernel version could not be determined" "proc=$(lp_resolve_proc)"
		return 0
	fi
	ver=$(lp_trim "$ver")
	out=$(lp_kernel_family "$ver")
	sev=${out%%|*}
	advice=${out#*|}
	lp_emit "$sev" kernel "Kernel family assessment" "version=$ver source=$src advice=$advice"
}
