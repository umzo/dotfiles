#!/bin/sh
# Ctrl-click されたリンクを macOS の open コマンドで開く。
# herdr はクリックしたリンクを HERDR_PLUGIN_CLICKED_URL で渡す
set -eu

url="${HERDR_PLUGIN_CLICKED_URL:-}"
log="${HERDR_PLUGIN_STATE_DIR:-${TMPDIR:-/tmp}}/open-file-link.log"
mkdir -p "$(dirname "$log")"

# file://host/path の形式なら、ホスト部を外してパーセントエンコードを戻す
path=$(printf '%s' "$url" | perl -pe 's{^file://[^/]*}{}; s/%([0-9A-Fa-f]{2})/chr(hex($1))/ge')

case "$path" in
  "~/"*) path="$HOME/${path#\~/}" ;;
esac

# path:12 や path:12:3 のように行番号が付いていて、そのままでは存在しない場合は外す
if [ ! -e "$path" ]; then
  stripped=$(printf '%s' "$path" | sed -E 's/(:[0-9]+){1,2}$//')
  [ -e "$stripped" ] && path="$stripped"
fi

printf '%s\t%s\t%s\n' "$(date '+%F %T')" "$url" "$path" >> "$log"

if [ ! -e "$path" ]; then
  echo "open-file-link: not found: $path" >&2
  exit 1
fi

exec open "$path"
