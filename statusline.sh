#!/usr/bin/env bash

input=$(cat)

mapfile -t fields < <(echo "$input" | jq -r '
(.model.display_name // ""),
((.context_window.used_percentage // "") | tostring),
((.rate_limits.five_hour.used_percentage // "") | tostring),
((.rate_limits.five_hour.resets_at // "") | tostring),
((.rate_limits.seven_day.used_percentage // "") | tostring),
(.workspace.project_dir // .workspace.current_dir // "" | split("/") | last)
')

model_name=$(echo "${fields[0]}" | grep -oiE '(Haiku|Sonnet|Opus) [0-9]+\.[0-9]+' | head -1)
[ -z "$model_name" ] && model_name=$(echo "${fields[0]}" | grep -oiE 'Haiku|Sonnet|Opus' | head -1)
ctx_used="${fields[1]}"
five_pct="${fields[2]}"
five_resets="${fields[3]}"
week_pct="${fields[4]}"
workspace="${fields[5]}"

make_bar() {
	local pct=$1 total=10
	local filled=$(printf '%.0f' "$(echo "$pct * $total / 100" | bc -l)")
	local empty=$((total - filled))
	[ "$filled" -gt 0 ] && printf '█%.0s' $(seq 1 "$filled")
	[ "$empty"  -gt 0 ] && printf '░%.0s' $(seq 1 "$empty")
}

workspace_dir=$(echo "$input" | jq -r '.workspace.project_dir // .workspace.current_dir // ""')
branch=$(git -C "$workspace_dir" rev-parse --abbrev-ref HEAD 2>/dev/null)

line1=""
[ -n "$model_name" ] && line1+="🤖 $model_name"
[ -n "$ctx_used" ] && [ "$ctx_used" != "null" ] && line1+="${line1:+  }🧠 $(printf '%.0f' "$ctx_used")%"
if [ -n "$workspace" ] && [ "$workspace" != "null" ]; then
	line1+="${line1:+  }📁 $workspace"
	[ -n "$branch" ] && line1+=" 🌿 $branch"
fi

line2=""
if [ -n "$five_pct" ] && [ "$five_pct" != "null" ]; then
	reset_str=""
	if [ -n "$five_resets" ] && [ "$five_resets" != "null" ]; then
		delta=$(( five_resets - $(date +%s) ))
		if [ "$delta" -gt 0 ]; then
			reset_str=" · reset in $(( delta/3600 ))h$(( (delta%3600)/60 ))m"
		fi
	fi
	line2+="⏱️ 5h [$(make_bar "$five_pct")] $(printf '%.0f' "$five_pct")%$reset_str"
fi
if [ -n "$week_pct" ] && [ "$week_pct" != "null" ]; then
	line2+="${line2:+  }⏱️ 7d [$(make_bar "$week_pct")] $(printf '%.0f' "$week_pct")%"
fi

out="${line1}${line2:+${line1:+\\n}$line2}"
[ -n "$out" ] && printf '%b' "$out"
