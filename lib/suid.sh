#!/usr/bin/env bash

LP_SUID_ALLOW="passwd chfn chsh chage expiry gpasswd newgrp su sudo sudoedit mount umount fusermount fusermount3 mount.nfs umount.nfs mount.cifs ping ping6 pkexec crontab at newuidmap newgidmap unix_chkpwd ssh-keysign Xorg.wrap"
LP_SGID_ALLOW="write wall tty crontab locate mail utempter screen ssh-keysign unix_chkpwd netreport postdrop"

lp_suid_allowed() {
	local base=$1
	[[ " $LP_SUID_ALLOW " == *" $base "* ]]
}

lp_sgid_allowed() {
	local base=$1
	[[ " $LP_SGID_ALLOW " == *" $base "* ]]
}

lp_scan_suid() {
	local root f base perms owner group suidbit sgidbit count=0
	root=$(lp_resolve_root)
	local -a prune=()
	mapfile -d '' -t prune < <(lp_prune_args)
	while IFS= read -r -d '' f; do
		base=${f##*/}
		perms=$(stat -c '%a' "$f" 2>/dev/null) || continue
		owner=$(lp_owner_of "$f")
		group=$(lp_group_of "$f")
		suidbit=$((8#$perms & 8#4000))
		sgidbit=$((8#$perms & 8#2000))
		if [ "$suidbit" -ne 0 ]; then
			if lp_suid_allowed "$base"; then
				continue
			fi
			lp_emit HIGH suid "Non-allowlisted setuid binary" "path=$f perms=$perms owner=$owner:$group"
			count=$((count + 1))
		elif [ "$sgidbit" -ne 0 ]; then
			if lp_sgid_allowed "$base"; then
				continue
			fi
			lp_emit MEDIUM suid "Non-allowlisted setgid binary" "path=$f perms=$perms owner=$owner:$group"
			count=$((count + 1))
		fi
	done < <(find "$root" "${prune[@]}" -type f -perm /6000 -print0 2>/dev/null | sort -z)
	if [ "$count" -eq 0 ]; then
		lp_note suid "No non-allowlisted SUID or SGID binaries found" "root=$root"
	fi
}
