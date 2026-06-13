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

# Account (from CLAUDE_CONFIG_DIR/.claude.json; not provided via statusline stdin)
CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME}"
ACCOUNT=$(jq -r '.oauthAccount.emailAddress // empty' "$CONFIG_DIR/.claude.json" 2>/dev/null)

# Cost
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
COST_FMT=$(printf '%.2f' "$COST")

# Duration
DURATION_MS=$(echo "$input" | jq -r '.cost.total_duration_ms // 0')
MINS=$((DURATION_MS / 60000))
SECS=$(((DURATION_MS % 60000) / 1000))

DARK_BLUE='\033[34m'

# Rate limits (Pro/Max only, may be absent)
RATE_5H="" RATE_7D="" ICON_5H="" ICON_7D="" COLOR_5H="" COLOR_7D="" RESET_5H="" RESET_7D=""
for window in five_hour seven_day; do
  USED_PCT=$(echo "$input" | jq -r ".rate_limits.${window}.used_percentage // empty" 2>/dev/null)
  [[ -z "$USED_PCT" ]] && continue
  REMAINING=$(printf '%.0f' "$(echo "100 - $USED_PCT" | bc)")
  RESETS_AT=$(echo "$input" | jq -r ".rate_limits.${window}.resets_at // empty" 2>/dev/null)
  # Icon: 🏝️ (70%+) → 🌴 (30-70%) → 🏜️ (<30%)
  if [[ $REMAINING -ge 70 ]]; then
    ICON="🏝️"; COLOR='\033[38;2;160;180;200m'
  elif [[ $REMAINING -ge 30 ]]; then
    ICON="🌴"; COLOR='\033[33m'
  else
    ICON="🏜️"; COLOR='\033[31m'
  fi
  # Reset time (formatted for 🌴/🏜️)
  RESET_FMT=""
  if [[ $REMAINING -lt 70 && -n "$RESETS_AT" ]]; then
    if [[ "$window" == "five_hour" ]]; then
      RESET_FMT=$(date -r "$RESETS_AT" '+%H:%M' 2>/dev/null)
    else
      RESET_FMT=$(date -r "$RESETS_AT" '+%-m/%-d' 2>/dev/null)
    fi
  fi
  if [[ "$window" == "five_hour" ]]; then
    RATE_5H="$REMAINING"; ICON_5H="$ICON"; COLOR_5H="$COLOR"; RESET_5H="$RESET_FMT"
  else
    RATE_7D="$REMAINING"; ICON_7D="$ICON"; COLOR_7D="$COLOR"; RESET_7D="$RESET_FMT"
  fi
done

# Format rate entry: "5h:97%" or "5h:23%/⏳13:00"
format_rate() {
  local label="$1" color="$2" pct="$3" reset="$4"
  if [[ -n "$reset" ]]; then
    echo -n "${label}:${color}${pct}%${RESET}/⏳${reset}"
  else
    echo -n "${label}:${color}${pct}%${RESET}"
  fi
}

# Build rate limit display (merge if same icon)
RATE_INFO=""
if [[ -n "$RATE_5H" && -n "$RATE_7D" ]]; then
  R5=$(format_rate "5h" "$COLOR_5H" "$RATE_5H" "$RESET_5H")
  R7=$(format_rate "7d" "$COLOR_7D" "$RATE_7D" "$RESET_7D")
  if [[ "$ICON_5H" == "$ICON_7D" ]]; then
    RATE_INFO=" ${ICON_5H} ${R5} ${R7}"
  else
    RATE_INFO=" ${ICON_5H} ${R5} ${ICON_7D} ${R7}"
  fi
elif [[ -n "$RATE_5H" ]]; then
  R5=$(format_rate "5h" "$COLOR_5H" "$RATE_5H" "$RESET_5H")
  RATE_INFO=" ${ICON_5H} ${R5}"
elif [[ -n "$RATE_7D" ]]; then
  R7=$(format_rate "7d" "$COLOR_7D" "$RATE_7D" "$RESET_7D")
  RATE_INFO=" ${ICON_7D} ${R7}"
fi

# Line 1: Model, Context bar, Rate limits
if [[ -n "$RATE_INFO" ]]; then
  echo -e "$MODEL_ICON ${DARK_BLUE}${MODEL}${RESET} | 🫧 $BAR ${PCT_COLOR}${PCT}%${RESET} |$RATE_INFO"
else
  echo -e "$MODEL_ICON ${DARK_BLUE}${MODEL}${RESET} | 🫧 $BAR ${PCT_COLOR}${PCT}%${RESET} | ${DIM}🏝️ 5h:--% 7d:--%${RESET}"
fi
# Line 2: Account, Folder, Repo(branch), Cost, Duration
ACCOUNT_INFO=""
[[ -n "$ACCOUNT" ]] && ACCOUNT_INFO="👤 $ACCOUNT | "
echo -e "${ACCOUNT_INFO}🏷  $FOLDER | $REPO_ICON $REPO_NAME($BRANCH) | \$${COST_FMT} | ⏱ ${MINS}m${SECS}s"
