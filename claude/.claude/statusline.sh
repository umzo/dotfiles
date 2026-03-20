#!/bin/bash
input=$(cat)

# Model (icon by prefix match)
MODEL=$(echo "$input" | jq -r '.model.display_name // "?"')
if [[ "$MODEL" == Opus* ]]; then
  MODEL_ICON="🐳"
elif [[ "$MODEL" == Sonnet* ]]; then
  MODEL_ICON="🐬"
else
  MODEL_ICON="🐟"
fi

# Directory
DIR=$(echo "$input" | jq -r '.workspace.current_dir // ""')
FOLDER="${DIR##*/}"

# Git repo info
REPO_ICON="🐙"
REPO_NAME=""
BRANCH=""
if [[ -d "$DIR/.git" ]] || git -C "$DIR" rev-parse --git-dir &>/dev/null; then
  REPO_ROOT=$(git -C "$DIR" rev-parse --show-toplevel 2>/dev/null)
  REPO_NAME="${REPO_ROOT##*/}"
  BRANCH=$(git -C "$DIR" branch --show-current 2>/dev/null)

  # Repo icon lookup from config (by repo name)
  ICON_CONF="$HOME/.claude/statusline_icons.conf"
  if [[ -f "$ICON_CONF" ]]; then
    while IFS='=' read -r name icon; do
      [[ "$name" =~ ^#.*$ || -z "$name" ]] && continue
      if [[ "$REPO_NAME" == "$name" ]]; then
        REPO_ICON="$icon"
        break
      fi
    done < "$ICON_CONF"
  fi
fi

# Context usage (colored bar)
USED=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
PCT=$((100 - USED))
FILLED=$((PCT / 10))
EMPTY=$((10 - FILLED))
RESET='\033[0m'
# Percent color based on remaining context
if [[ $PCT -le 30 ]]; then
  PCT_COLOR='\033[31m'   # red
elif [[ $PCT -le 70 ]]; then
  PCT_COLOR='\033[33m'   # yellow
else
  PCT_COLOR='\033[38;2;160;180;200m'   # muted blue gray
fi
BLUE='\033[34m'
DIM='\033[2m'
BAR=""
for ((i=0; i<FILLED; i++)); do BAR+="${BLUE}●${RESET}"; done
for ((i=0; i<EMPTY; i++)); do BAR+="${DIM}○${RESET}"; done

# Cost
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
COST_FMT=$(printf '%.2f' "$COST")

# Duration
DURATION_MS=$(echo "$input" | jq -r '.cost.total_duration_ms // 0')
MINS=$((DURATION_MS / 60000))
SECS=$(((DURATION_MS % 60000) / 1000))

DARK_BLUE='\033[34m'

# Line 1: Model, Context bar, Cost, Duration
echo -e "$MODEL_ICON ${DARK_BLUE}${MODEL}${RESET} | 🫧 $BAR ${PCT_COLOR}${PCT}%${RESET} | \$${COST_FMT} | ⏱ ${MINS}m${SECS}s"
# Line 2: Folder, Repo(branch)
echo "🏷  $FOLDER | $REPO_ICON $REPO_NAME($BRANCH)"
