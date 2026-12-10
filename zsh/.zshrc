# ============================================================
#   Environment Variables / PATH
# ============================================================

# 入れ子シェル（tmux等）で .zshrc が再読込されても PATH が重複しないようにする
typeset -U path PATH

# Homebrew (Apple Silicon: パス固定のためサブプロセスを避けて静的エクスポート)
export HOMEBREW_PREFIX="/opt/homebrew"
export HOMEBREW_CELLAR="/opt/homebrew/Cellar"
export HOMEBREW_REPOSITORY="/opt/homebrew"
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}"
export MANPATH="/opt/homebrew/share/man${MANPATH+:$MANPATH}:"
export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"
export PATH="/opt/homebrew/opt/grep/libexec/gnubin:$PATH"

# mise
eval "$(mise activate zsh)"

# カスタムラッパースクリプト
export PATH="$HOME/.local/bin:$PATH"

# XDG Base Directory
export XDG_CONFIG_HOME="$HOME/.config"

# lazygit
export LG_CONFIG_FILE="$HOME/.config/lazygit/config.yml"

# Default editor
export EDITOR=nvim

# pkg-config (for phpenv etc.)
export PKG_CONFIG_PATH="/usr/local/opt/openssl@1.1/lib/pkgconfig:/usr/local/opt/libzip/lib/pkgconfig:/usr/local/opt/zlib/lib/pkgconfig:/usr/local/opt/bzip2/lib/pkgconfig:/usr/local/opt/oniguruma/lib/pkgconfig"
export LDFLAGS="-L/usr/local/opt/zlib/lib -L/usr/local/opt/bzip2/lib"
export CPPFLAGS="-I/usr/local/opt/zlib/include -I/usr/local/opt/bzip2/include"

# git: リモートブランチ推測を無効化（checkout/switch補完の高速化）
export GIT_COMPLETION_CHECKOUT_NO_GUESS=1

# ============================================================
#   History Settings
# ============================================================

HISTFILE=~/.zsh_history
setopt EXTENDED_HISTORY
setopt hist_ignore_all_dups   # 重複を表示しない
setopt hist_save_no_dups      # 重複保存時は古い方を削除
setopt inc_append_history     # コマンド実行ごとに即座に履歴ファイルへ追記（シェル終了を待たない）
unsetopt share_history        # ペイン間のリアルタイム履歴共有を無効化

alias history='fc -lt "%F %T" 1'

# ============================================================
#   Sheldon Plugin Manager
# ============================================================

# zsh-autosuggestions: プラグイン読み込み前に設定（デフォルト値の上書き）
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20        # 20文字超の入力で履歴検索を停止
ZSH_AUTOSUGGEST_MANUAL_REBIND=1           # precmd毎のウィジェット再バインドを抑制
ZSH_AUTOSUGGEST_STRATEGY=(history)        # completion strategyを使わず履歴のみ

# fast-syntax-highlighting: 512文字超のバッファでハイライトをスキップ
ZSH_HIGHLIGHT_MAXLENGTH=512

# sheldon: プラグインソースをキャッシュ（plugins.toml変更時のみ再生成）
_sheldon_cache="${XDG_CACHE_HOME:-$HOME/.cache}/sheldon/source.zsh"
_sheldon_toml="${XDG_CONFIG_HOME:-$HOME/.config}/sheldon/plugins.toml"
if [[ ! -f "$_sheldon_cache" || "$_sheldon_toml" -nt "$_sheldon_cache" ]]; then
  mkdir -p "${_sheldon_cache:h}"
  sheldon source > "$_sheldon_cache"
fi
source "$_sheldon_cache"
unset _sheldon_cache _sheldon_toml

# fast-syntax-highlighting: 全chromaを無効化
# chromaは各コマンド固有の高度なハイライトを提供するが、
# サブプロセス経由でコマンドを実行するため毎キーストロークのレイテンシに影響する。
# unsetにより [[ -n ... ]] チェックがfalseになりchromaブロックを完全スキップ。
# (=0 では非空文字列としてtrueになり、ブロックに入って失敗コマンドを実行していた)
# 基本的なシンタックスハイライト（コマンド/引数/パスの色分け）は維持される。
unset 'FAST_HIGHLIGHT[chroma-git]'    # git (git remote, git rev-parse等を実行)
unset 'FAST_HIGHLIGHT[chroma-hub]'    # hub (git操作)
unset 'FAST_HIGHLIGHT[chroma-lab]'    # lab (git操作)
unset 'FAST_HIGHLIGHT[chroma-docker]' # docker (サブコマンド検証)
unset 'FAST_HIGHLIGHT[chroma-make]'   # make (ターゲット検証)

# fast-syntax-highlighting: ブラケット対応チェックを無効化（毎キーストロークの文字列解析を削減）
FAST_HIGHLIGHT[use_brackets]=0

# ============================================================
#   Completions
# ============================================================

# sheldon読み込み後にcompinitを実行（プラグインのfpath拡張を反映）
# .zcompdumpは1日1回だけ再生成し、それ以外はキャッシュを利用
autoload -Uz compinit
if [[ -n ${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
  compinit
else
  compinit -C
fi

autoload -U +X bashcompinit && bashcompinit
complete -o nospace -C /opt/homebrew/bin/terraform terraform

# 補完結果のキャッシュ（git branch等の重い補完を高速化）
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compcache"

# ドットファイル（.で始まるファイル）も補完候補に表示
setopt GLOB_DOTS

# ============================================================
#   Aliases
# ============================================================

alias vi='nvim'
alias c='cursor'
alias godot='/Applications/Godot.app/Contents/MacOS/Godot'

# colordiff
if command -v colordiff &> /dev/null; then
  alias diff='colordiff -u'
else
  alias diff='diff -u'
fi

# eza (ls replacement)
if command -v eza &> /dev/null; then
  alias ls='eza --icons'
  alias ll='eza -l --git --icons'
  alias la='eza -la --git --icons'
  alias lt='eza --tree --level=2 --icons'
fi

# bat (cat replacement)
if command -v bat &> /dev/null; then
  alias cat='bat --paging=never'
  alias catp='bat'  # with pager
fi

# headroom (AIコンテキスト圧縮)
if command -v headroom &> /dev/null; then
  export HEADROOM_UPDATE_CHECK=off              # PyPI更新チェック無効
  export HEADROOM_EMBEDDER_RUNTIME=pytorch_mps  # Apple GPU offload (Mac)
  alias hcc='headroom wrap claude'              # Claude Code を headroom 経由で起動
fi

# aa: テキストをアスキーアートで大きく表示（日本語対応・ターミナル幅自動調整）
# 依存: python3, pillow (pip install pillow)
# フォント: macOS ヒラギノ角ゴシック W6
aa() {
  if [[ -z "$1" ]]; then
    echo "Usage: aa <text>"
    return 1
  fi
  local cols=$(tput cols)
  python3 -c "
from PIL import Image, ImageDraw, ImageFont
import sys

text = sys.argv[1]
max_width = int(sys.argv[2]) // 2  # '██'が2文字幅のため半分
font_path = '/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc'

# ターミナル幅に収まるようフォントサイズを算出（8〜20px）
base_size = 20
font = ImageFont.truetype(font_path, base_size)
bbox = font.getbbox(text)
text_width = bbox[2] - bbox[0]
if text_width > 0:
    size = max(8, min(base_size, int(base_size * max_width / text_width)))
    if size != base_size:
        font = ImageFont.truetype(font_path, size)
        bbox = font.getbbox(text)

# テキストを画像に描画し、ピクセルをブロック文字に変換
pad = 2
img = Image.new('L', (bbox[2] - bbox[0] + pad * 2, bbox[3] - bbox[1] + pad * 2), 255)
ImageDraw.Draw(img).text((-bbox[0] + pad, -bbox[1] + pad), text, font=font, fill=0)
for y in range(img.height):
    line = ''.join('██' if img.getpixel((x, y)) < 128 else '  ' for x in range(img.width)).rstrip()
    if line:
        print(line)
" "$*" "$cols"
}

# yazi
function y() {
  export YAZI_START_DIR="$PWD"
  yazi "$@"
}

# zoxide
eval "$(zoxide init zsh)"

# direnv
eval "$(direnv hook zsh)"

# wtp
eval "$(wtp shell-init zsh)"

# ============================================================
#   iTerm2 Shell Integration
# ============================================================

# 作業ディレクトリをiTerm2に通知（tmux内でもCommand+Clickでファイルを開けるようにする）
precmd_iterm2_cwd() {
  printf '\e]7;file://%s%s\e\\' "$HOST" "$PWD"
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd precmd_iterm2_cwd

# ============================================================
#   Tab Name Functions (Ghostty / iTerm2)
# ============================================================
# Ghosttyのタブを優先し、見つからなければiTerm2のタブを対象にする。
# どちらも起動していないアプリは起動させない（is running で確認）。

# 現在のシェルが表示されている端末のttyを返す（tmux内ならtmuxクライアント側のtty）
_tab_tty() {
  if [[ -n $TMUX ]]; then
    tmux display-message -p '#{client_tty}'
  else
    tty
  fi
}

# Ghostty: ttyで特定したタブの名前を操作する
#   引数: <tty> get            → タブ名を出力（tnで設定した名前、未設定なら表示中のタイトル）
#         <tty> set <name>     → タブ名を設定
#   該当タブがなければ終了コード1
_ghostty_tab() {
  local result
  result=$(osascript - "$@" <<'EOF'
on run argv
  set targetTTY to item 1 of argv
  set mode to item 2 of argv
  if application "Ghostty" is not running then return "__NOT_FOUND__"
  tell application "Ghostty"
    repeat with w in windows
      repeat with t in tabs of w
        repeat with s in terminals of t
          if tty of s is targetTTY then
            if mode is "set" then
              set name override of t to (item 3 of argv)
              return ""
            end if
            if name override of t is not "" then return name override of t
            return name of t
          end if
        end repeat
      end repeat
    end repeat
  end tell
  return "__NOT_FOUND__"
end run
EOF
  ) || return 1
  [[ $result == "__NOT_FOUND__" ]] && return 1
  [[ -n $result ]] && print -r -- "$result"
  return 0
}

# iTerm2: 前面ウィンドウの現在タブの名前を操作する（従来の挙動）
#   引数: get / set <name>
_iterm2_tab() {
  osascript - "$@" <<'EOF'
on run argv
  if application "iTerm2" is not running then error "iTerm2 is not running"
  tell application "iTerm2"
    if item 1 of argv is "set" then
      tell current tab of current window
        repeat with s in sessions
          tell s to set name to (item 2 of argv)
        end repeat
      end tell
      return ""
    end if
    return name of current session of current tab of current window
  end tell
end run
EOF
}

# tn: タブ名を設定（タブ内の全ペインに適用）
tn() {
  if [[ -z "$1" ]]; then
    echo "Usage: tn <tab_name>"
    return 1
  fi
  _ghostty_tab "$(_tab_tty)" set "$1" && return 0
  _iterm2_tab set "$1" >/dev/null
}

# tn-s: 現在のタブ名を取得
tn-s() {
  _ghostty_tab "$(_tab_tty)" get && return 0
  # iTerm2はセッション名の末尾に " (実行中のコマンド)" が付くため除去する
  _iterm2_tab get | sed 's/ ([^)]*)$//'
}

# ============================================================
#   herdr Workspace Functions
# ============================================================

# herdr のペインでは、Claude Code などが OSC 8 のリンクを出力するようにする。
# TERM_PROGRAM=herdr は OSC 8 に対応していると判断されず、リンクが「名前 (URL)」の文字になるため。
# OSC 8 の file:// リンクは、herdr-plugins/open-file-link が Ctrl-click で開く
[[ "$TERM_PROGRAM" == "herdr" ]] && export FORCE_HYPERLINK=1

# herdr のペインでは、lazygit の e でファイルを右の pane の nvim で開く（lazygit/.config/lazygit/herdr.yml）。
# lazygit の中で nvim を開くと、戻ったあと pane が空白になるため
[[ "$TERM_PROGRAM" == "herdr" ]] && export LG_CONFIG_FILE="$LG_CONFIG_FILE,$HOME/.config/lazygit/herdr.yml"

# _wt_path <repo> <branch>: branch を checkout している worktree のパスを出す（なければ空）
_wt_path() {
  git -C "$1" worktree list --porcelain 2>/dev/null |
    awk -v b="branch refs/heads/$2" '/^worktree /{p=substr($0,10)} $0==b{print p; exit}'
}

# hw: wtp で worktree を作って初期化し、herdr の workspace で開く
#   使い方: hw <branch>（git リポジトリの中で、herdr のサーバーが動いているときに実行する）
#   初期化（ファイルのコピー・依存のインストール）は、リポジトリの .wtp.yml の post_create が行う
#   pane の分割とツールの起動は、herdr のプラグイン（worktree.opened）が行う
#   worktree がすでにあれば作らずに開き、herdr の通知で知らせる
#   既存の worktree は、ブランチ名と worktree 名（ディレクトリ名）のどちらでも見つける
hw() {
  if [[ -z "$1" ]]; then
    echo "Usage: hw <branch>"
    return 1
  fi
  local branch=$1 repo wt existed=
  repo=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "hw: git リポジトリの中で実行してください"
    return 1
  }

  # wtp cd はブランチ名と worktree 名の両方で探す（wtp の hook は cd するため command で呼ぶ）
  wt=$(cd "$repo" && command wtp cd "$branch" 2>/dev/null)
  if [[ -n $wt ]]; then
    existed=1
  else
    # ローカルか origin にあるブランチはそのまま使い、なければ新しく作る
    if git -C "$repo" show-ref --quiet "refs/heads/$branch" ||
       git -C "$repo" show-ref --quiet "refs/remotes/origin/$branch"; then
      (cd "$repo" && wtp add "$branch") || return 1
    else
      (cd "$repo" && wtp add -b "$branch") || return 1
    fi
    wt=$(_wt_path "$repo" "$branch")
    [[ -z $wt ]] && { echo "hw: $branch の worktree が見つかりません"; return 1; }
  fi

  herdr worktree open --cwd "$repo" --path "$wt" --focus >/dev/null || return 1

  # --focus で画面が切り替わり、この pane の出力は見えないため、herdr の通知でも知らせる
  if [[ -n $existed ]]; then
    echo "hw: 既存の worktree を開きました: $wt"
    # worktree 名で見つけた場合は、指定と違うブランチのことがあるため、実際のブランチを出す
    # herdr は通知を1件ずつ出し、表示中は busy で断るため、最大3秒送り直す
    local body="$(git -C "$wt" branch --show-current 2>/dev/null) ($wt)" i
    for i in {1..6}; do
      herdr notification show "既存の worktree を開きました" --body "$body" |
        jq -e '.result.reason == "busy"' >/dev/null || break
      sleep 0.5
    done
  fi
}

# hwd: hw で作った workspace・worktree・ブランチをまとめて削除する
#   使い方: hwd <branch>（同じリポジトリの、削除する worktree の外で実行する）
#   未コミットの変更がある worktree と、マージされていないブランチは削除せずに止まる
hwd() {
  if [[ -z "$1" ]]; then
    echo "Usage: hwd <branch>"
    return 1
  fi
  local branch=$1 wt ws id
  wt=$(_wt_path . "$branch")
  [[ -z $wt ]] && { echo "hwd: $branch の worktree が見つかりません"; return 1; }
  [[ $PWD/ == $wt/* ]] && { echo "hwd: 削除する worktree の外で実行してください"; return 1; }

  # workspace が開いていれば閉じる
  ws=$(herdr workspace list 2>/dev/null |
    jq -r --arg p "$wt" '.result.workspaces[] | select(.worktree.checkout_path == $p) | .workspace_id')
  for id in ${(f)ws}; do
    herdr workspace close "$id" >/dev/null || return 1
  done

  git worktree remove "$wt" || return 1
  git branch -d "$branch"
}

# ============================================================
#   Safety Functions
# ============================================================

# terraform: 危険なコマンドを無効化
_terraform() {
  case $1 in
    apply|destroy|import|state)
      echo "⚠️  terraform $1 is disabled for safety. Please use Terraform Cloud."
      ;;
    taint|untaint)
      echo "⚠️  terraform $1 is disabled for safety. Please use Terraform Cloud."
      ;;
    *)
      command terraform "$@"
      ;;
  esac
}

# git: force push時に確認
function git() {
  if [[ $1 == "push" && $2 == "-f" ]]; then
    echo "本当に強制プッシュ（git push -f）を実行しますか？ [y/N]"
    read answer
    if [[ $answer != "y" ]]; then
      echo "強制プッシュはキャンセルされました。"
      return 1
    fi
  fi
  command git "$@"
}

# 確認プロンプト (必要に応じてaliasで使用)
confirm_command() {
  echo "実行するには 'y' を、キャンセルするには 'n' を入力してください: $*"
  read -q "response?"
  echo
  if [[ $response =~ ^[Yy]$ ]]; then
    "$@"
  else
    echo "キャンセルされました"
  fi
}
# alias rm="confirm_command rm"

# zsh-autosuggestions: Ctrl+F で単語単位の部分補完（空白区切り）
# NOTE: vi-forward-blank-word等のzsh組み込みウィジェットはzsh-autosuggestionsに
# フックされており、カスタムウィジェット内から呼び出すと複数回トリガーされて
# 文字が重複する問題が発生する。そのため、BUFFER/POSTDISPLAY/CURSORを直接操作する。
_autosuggest_partial_word() {
  # サジェストがなければ通常の1文字移動
  if [[ -z "$POSTDISPLAY" ]]; then
    zle .forward-char
    return
  fi

  # サジェストをバッファに追加
  local suggestion="$POSTDISPLAY"
  BUFFER="$BUFFER$suggestion"
  POSTDISPLAY=""

  # 空白をスキップ
  while [[ $CURSOR -lt ${#BUFFER} && "${BUFFER:$CURSOR:1}" == " " ]]; do
    ((CURSOR++))
  done

  # /で始まる場合は/を含めて進む
  if [[ "${BUFFER:$CURSOR:1}" == "/" ]]; then
    ((CURSOR++))
  fi

  # 次の区切り（空白または/）まで進む
  while [[ $CURSOR -lt ${#BUFFER} && "${BUFFER:$CURSOR:1}" != " " && "${BUFFER:$CURSOR:1}" != "/" ]]; do
    ((CURSOR++))
  done

  # カーソル以降を再びサジェストに戻す
  if [[ $CURSOR -lt ${#BUFFER} ]]; then
    POSTDISPLAY="${BUFFER:$CURSOR}"
    BUFFER="${BUFFER:0:$CURSOR}"
  fi

}
zle -N _autosuggest_partial_word
bindkey '^F' _autosuggest_partial_word

# zsh-autosuggestions: Ctrl+E でサジェスト全体を受け入れ（サジェストがない時は行末移動）
_autosuggest_accept_or_end_of_line() {
  if [[ -n "$POSTDISPLAY" ]]; then
    # サジェストがあれば全体を受け入れ
    zle autosuggest-accept
  else
    # なければ通常の行末移動
    zle end-of-line
  fi
}
zle -N _autosuggest_accept_or_end_of_line
bindkey '^E' _autosuggest_accept_or_end_of_line

# ============================================================
#   Starship Prompt
# ============================================================
eval "$(starship init zsh)"

# ============================================================
#   Local Settings (tokens, secrets, etc.)
# ============================================================

# GITHUB_TOKEN等の秘密情報は ~/.zshrc.local に記載して読み込む
[[ -f "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
export PATH="/opt/homebrew/opt/libpq/bin:$PATH"

# cc-tab-beacon
source "/Volumes/Develop/cc-tab-beacon/shell/cc-tab-beacon.zsh"

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/umzo/.lmstudio/bin"
# End of LM Studio CLI section

# google-cloud-sdk
source "$(brew --prefix)/share/google-cloud-sdk/path.zsh.inc"
source "$(brew --prefix)/share/google-cloud-sdk/completion.zsh.inc"
