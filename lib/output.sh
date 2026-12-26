#!/usr/bin/env bash

LP_JSON_BUF=""
LP_EMIT_COUNT=0
LP_MIN_SEVERITY="low"
LP_QUIET=0
LP_JSON=0

lp_json_str() {
	local s=$1
	s=${s//\\/\\\\}
	s=${s//\"/\\\"}
	s=${s//$'\t'/ }
	s=${s//$'\n'/ }
	printf '%s' "$s"
}

lp_diag() {
	if [ "$LP_QUIET" -eq 0 ]; then
		printf '[linproo] %s\n' "$1" >&2
	fi
}

lp_emit() {
	local sev=${1^^} section=$2 title=$3 evidence=$4 rank_min rank
	rank_min=$(lp_sev_rank "$LP_MIN_SEVERITY")
	rank=$(lp_sev_rank "$sev")
	if [ "$rank" -eq 0 ] || [ "$rank" -lt "$rank_min" ]; then
		return 0
	fi
	LP_EMIT_COUNT=$((LP_EMIT_COUNT + 1))
	if [ "$LP_JSON" -eq 1 ]; then
		LP_JSON_BUF+=$(printf '{"severity":"%s","section":"%s","title":"%s","evidence":"%s"},' \
			"$(lp_json_str "$sev")" "$(lp_json_str "$section")" "$(lp_json_str "$title")" "$(lp_json_str "$evidence")")
	else
		local t=${title//|/ } e=${evidence//|/ }
		t=${t//$'\t'/ }
		t=${t//$'\n'/ }
		e=${e//$'\t'/ }
		e=${e//$'\n'/ }
		printf '%s|%s|%s|%s\n' "$sev" "$section" "$t" "$e"
	fi
}

lp_note() {
	lp_emit LOW "$1" "$2" "$3"
}

lp_output_finish() {
	local label=$1
	if [ "$LP_JSON" -eq 1 ]; then
		local buf=${LP_JSON_BUF%,}
		printf '{"tool":"linproo","version":"%s","mode":"%s","root":"%s","finding_count":%s,"findings":[%s]}\n' \
			"$LP_VERSION" "$(lp_json_str "$label")" "$(lp_json_str "$(lp_resolve_root)")" "$LP_EMIT_COUNT" "$buf"
	else
		lp_diag "scan complete: $LP_EMIT_COUNT finding(s)"
	fi
}
