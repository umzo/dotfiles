#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Add Task
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 📝
# @raycast.argument1 { "type": "text", "placeholder": "タスク内容" }
# @raycast.argument2 { "type": "text", "placeholder": "期限 yyyy-mm-dd", "optional": true }

VAULT_DIR="/Volumes/Develop/my-obsidian/second-brain" # ← Vaultのパスに変更
DAILY_DIR="$VAULT_DIR/02_Daily"                       # ← デイリーノートのディレクトリに変更

TODAY=$(date +"%Y-%m-%d")
DAILY_NOTE="$DAILY_DIR/$TODAY.md"

TASK="$1"
DUE="$2"

# デイリーノートがなければ作成
if [ ! -f "$DAILY_NOTE" ]; then
  echo "# $TODAY" >"$DAILY_NOTE"
  echo "" >>"$DAILY_NOTE"
fi

# 期限の変換
if [ -n "$DUE" ]; then
  case "$DUE" in
    today)
      DUE=$(date +"%Y-%m-%d")
      ;;
    tomorrow)
      DUE=$(date -v+1d +"%Y-%m-%d")
      ;;
    "next week")
      DOW=$(date +%u) # 1=月 ... 7=日
      DAYS_UNTIL_MON=$(((8 - DOW) % 7))
      [ "$DAYS_UNTIL_MON" -eq 0 ] && DAYS_UNTIL_MON=7
      DUE=$(date -v+${DAYS_UNTIL_MON}d +"%Y-%m-%d")
      ;;
  esac
  LINE="- [ ] #task $TASK [due:: $DUE]"
else
  LINE="- [ ] #task $TASK [due:: $TODAY]"
fi

echo "$LINE" >>"$DAILY_NOTE"
echo "タスクを追加しました: $TASK"
