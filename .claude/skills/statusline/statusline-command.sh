#!/usr/bin/env bash
input=$(cat)

# This script lives at <claude-config-dir>/skills/statusline/, so derive that
# config dir from the script's own location instead of hardcoding a home path —
# the repo is shared across devices and users. CLAUDE_CONFIG_DIR wins when set.
claude_dir=${CLAUDE_CONFIG_DIR:-$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)}

# `jq` isn't present in the Windows statusline environment, so extract fields
# with sed instead. Standard BRE — no GNU-only features.
extract_string() {
  printf '%s' "$1" | sed -n "s/.*\"$2\":\"\\([^\"]*\\)\".*/\\1/p" | head -n1
}
extract_number() {
  printf '%s' "$1" | sed -n "s/.*\"$2\":\\([0-9][0-9]*\\).*/\\1/p" | head -n1
}

raw_cwd=$(extract_string "$input" "current_dir")
[ -z "$raw_cwd" ] && raw_cwd=$(extract_string "$input" "cwd")

# JSON encodes backslashes as \\, so collapse them to single backslashes.
unescaped_cwd=$(printf '%s' "$raw_cwd" | sed 's|\\\\|\\|g')

# Normalize C:\foo\bar -> /C/foo/bar on Windows; passthrough on Mac/Linux.
if [ "${unescaped_cwd:1:1}" = ":" ]; then
  drive=$(printf '%s' "${unescaped_cwd:0:1}" | tr '[:lower:]' '[:upper:]')
  rest="${unescaped_cwd:2}"
  cwd="/${drive}$(printf '%s' "$rest" | tr '\\' '/')"
else
  cwd="$unescaped_cwd"
fi

branch=$(git -C "$cwd" --no-optional-locks rev-parse --abbrev-ref HEAD 2>/dev/null)
# Both fields live in the statusline JSON's nested "context_window" object; the
# flat sed extractors find them regardless of nesting.
used=$(extract_number "$input" "used_percentage")
tokens=$(extract_number "$input" "total_input_tokens")
model=$(extract_string "$input" "display_name" | sed 's/ ([^)]*)$//')
# effort.level is a string field
effort=$(extract_string "$input" "level")

# `/effort ultracode` is "xhigh + workflow orchestration", but the statusline
# payload reports effort.level as plain "xhigh" with no field distinguishing it.
# The one real-state source is the global command history: every history.jsonl
# entry carries its sessionId, so find the most recent "/effort <level>" command
# for THIS session and flag ultracode if that was the last selection. Matching on
# sessionId keeps tabs independent; reading the actual command avoids guessing.
session_id=$(extract_string "$input" "session_id")
ultracode=""
effort_sel=""
history_file="$claude_dir/history.jsonl"
if [ -n "$session_id" ] && [ -f "$history_file" ]; then
  last_effort_cmd=$(grep -F "\"sessionId\":\"$session_id\"" "$history_file" \
    | grep -F '"display":"/effort ' | tail -n1)
  effort_sel=$(printf '%s' "$last_effort_cmd" \
    | sed -n 's/.*"display":"\/effort \([A-Za-z]*\)".*/\1/p')
fi
# A session /effort command (above) overrides the configured default. With no
# such command — e.g. a freshly started session — fall back to the persistent
# default: ultracode is stored as a boolean "ultracode": true (effortLevel
# stays "xhigh"), so check that flag in settings.json.
# Guard: only apply the ultracode default when the payload also reports xhigh;
# this prevents falsely labelling a medium/high session that simply has no
# /effort entry yet (e.g. the very first turn of a new plain-effort session).
settings_file="$claude_dir/settings.json"
if [ -z "$effort_sel" ] \
   && [ "$effort" = "xhigh" ] \
   && grep -qE '"ultracode"[[:space:]]*:[[:space:]]*true' "$settings_file" 2>/dev/null; then
  effort_sel="ultracode"
fi
[ "$effort_sel" = "ultracode" ] && ultracode=1

# Collapse the macOS data-volume firmlink for projects to just the project
# folder name: when cwd is exactly /System/Volumes/Data/projects/<subdir>
# (a single level under projects), show <subdir> instead of the full path.
# Deeper paths keep the full path; git above still runs against the real $cwd.
display_cwd="$cwd"
case "$cwd" in
  /System/Volumes/Data/projects/*/*) ;;
  /System/Volumes/Data/projects/?*)
    display_cwd="${cwd#/System/Volumes/Data/projects/}" ;;
esac

GOLD='\033[38;2;183;153;0m'
TEAL='\033[38;2;0;168;154m'
GRAY='\033[38;2;128;128;128m'
RESET='\033[0m'
if [ -n "$branch" ]; then
  printf "${GOLD}%s${RESET} | ${TEAL}%s${RESET}" "$display_cwd" "$branch"
else
  printf "${GOLD}%s${RESET}" "$display_cwd"
fi
# Model and effort use a temperature scale: the stronger the model or the
# higher the effort, the hotter the color. Unknown values stay gray.
TEMP_FREEZING='\033[38;2;60;140;255m'
TEMP_COOL='\033[38;2;0;175;175m'
TEMP_WARM='\033[38;2;215;170;0m'
TEMP_HOT='\033[38;2;235;120;0m'
TEMP_RED_HOT='\033[38;2;220;40;40m'
case "$(printf '%s' "$model" | tr '[:upper:]' '[:lower:]')" in
  *haiku*) MODEL_COLOR=$TEMP_FREEZING ;;
  *sonnet*) MODEL_COLOR=$TEMP_COOL ;;
  *opus*) MODEL_COLOR=$TEMP_HOT ;;
  *fable*) MODEL_COLOR=$TEMP_RED_HOT ;;
  *) MODEL_COLOR=$GRAY ;;
esac
case "$effort" in
  low) EFFORT_COLOR=$TEMP_FREEZING ;;
  medium) EFFORT_COLOR=$TEMP_COOL ;;
  high) EFFORT_COLOR=$TEMP_WARM ;;
  xhigh) EFFORT_COLOR=$TEMP_HOT ;;
  max) EFFORT_COLOR=$TEMP_RED_HOT ;;
  *) EFFORT_COLOR=$GRAY ;;
esac
# Model display name, e.g. "Claude Sonnet 4.5"
if [ -n "$model" ]; then
  printf " | ${MODEL_COLOR}%s${RESET}" "$model"
fi
# Effort level, e.g. "medium", only shown when present.
# When the session's last /effort selection was "ultracode", label it
# "ultracode(<level>)" where <level> is the payload's resolved effort.
# When it was "auto", label it "auto(<level>)" likewise.
# Plain selections and the default case just show the raw level string.
# The color always follows the resolved level.
if [ -n "$effort" ]; then
  if [ -n "$ultracode" ]; then
    printf " | ${EFFORT_COLOR}ultracode(%s)${RESET}" "$effort"
  elif [ "$effort_sel" = "auto" ]; then
    printf " | ${EFFORT_COLOR}auto(%s)${RESET}" "$effort"
  else
    printf " | ${EFFORT_COLOR}%s${RESET}" "$effort"
  fi
fi
# Show absolute context usage as a rounded "k" token count with the percentage
# in parens, e.g. "469k (11%)". Fall back gracefully if a field is missing.
# Colored by percentage: below 20 green, 20 to 50 yellow, above 50 red. The
# shades are darker than pure ANSI colors so they read on light and dark themes.
USAGE_COLOR=$GRAY
if [ -n "$used" ]; then
  if [ "$used" -lt 20 ]; then
    USAGE_COLOR='\033[38;2;0;175;80m'
  elif [ "$used" -le 50 ]; then
    USAGE_COLOR='\033[38;2;215;170;0m'
  else
    USAGE_COLOR='\033[38;2;220;60;60m'
  fi
fi
if [ -n "$tokens" ]; then
  ktok=$(( (tokens + 500) / 1000 ))
  if [ -n "$used" ]; then
    printf " | ${USAGE_COLOR}%sk (%s%%)${RESET}" "$ktok" "$used"
  else
    printf " | ${GRAY}%sk${RESET}" "$ktok"
  fi
elif [ -n "$used" ]; then
  printf " | ${USAGE_COLOR}%s%%${RESET}" "$used"
fi
