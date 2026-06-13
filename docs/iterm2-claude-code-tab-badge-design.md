# iTerm2 × Claude Code タブ状態・進捗バッジ ― 設計と知見（自作・独立リポジトリ用）

作成日: 2026-06-07

## このドキュメントの位置づけ

- **完全に独立したリポジトリ**として、iTerm2 タブに Claude Code の「状態」と「タスク進捗」を表示するツールを自作するための、**要件・設計・技術的知見の引き継ぎ資料**。
- 広域の事前調査（既存ツール比較・iTerm2 拡張手段の概観）は [`iterm2-claude-code-tab-status-research.md`](./iterm2-claude-code-tab-status-research.md) を参照。
- このファイル単体で新リポジトリの `DESIGN.md` / `README` の元になるよう、自己完結的に書いている。
- **新しい Claude セッションは、まず §0（確定事項）→ §4（技術的知見）→ §5（アーキテクチャ）の順で読めば実装に入れる。**

---

## 0. 設計判断サマリ（確定 2026-06-07）

| 項目 | 決定 | 含意 |
|---|---|---|
| アーキテクチャ | **hook ベース**（TabChroma と同じ） | Claude の協力なしで状態は自動表示。全タブ独立。 |
| **タブ色** | **Claude の状態で塗る（TabChroma そのまま）** | working=青 / done=緑 / permission=赤 等。**手動のタスク種別色は使わない**（ツールが色を所有・リセットする）。→ 種別→色マップ・「要対応時の一時上書き→復元」は**不要**。 |
| タイトル | 状態を表示（絵文字/ラベル）。**ON/OFF 可** | TabChroma の title 機能相当。 |
| **バッジ** | **Claude が書く「意味的進捗」**（例 `実装中 3/5`）。**ON/OFF 可** | hook だけでは出せないため、Claude が進捗を書く小さな仕組みを上乗せする（§5.4）。TabChroma に無い唯一の追加要素。 |
| 終了時 | タブ色・バッジをリセット | Claude Code に SessionEnd hook が無いため `claude()` ラッパーで対応。 |

> 重要: 「タブ色＝状態」を選んだので、**従来の手動タスク種別色はこのツールでは表現しない**。これはユーザーの明示的な選択（TabChroma 流に寄せる）。

---

## 1. 背景と目的 (Why)

- タブごとに Claude Code の状態・進捗を持ち、**iTerm2 のタブを見るだけで「どのタブが何をしているか・どこまで進んだか」が分かる**仕組みを作りたい。
- 当初はホバー表示を検討したが iTerm2 にホバーツールチップ API は無く断念。**バッジ（背景の大きい透過文字）** に進捗を出す方向に決定。

---

## 2. 方針: TabChroma は採用せず、自作する

TabChroma（[JCPetrelli/TabChroma](https://github.com/JCPetrelli/TabChroma)）を導入・検証した結果、**不採用**とし、知見を流用して自作する。

### 不採用の理由

| 観点 | 内容 |
|---|---|
| 目標未達 | バッジ文字が「プロジェクト名 / 状態ラベル」固定で**変更不可**。当初目標の「進捗テキスト表示」ができない。 |
| 素で動かない | 当方の Claude Code 環境では**パッチ無しでは一切動作しなかった**（§4.3 の `/dev/tty` 問題）。 |
| 保守性 | パッチは更新/再インストールで**上書きされ元に戻る**。star 数も少なく継続性に不安。 |
| 依存方針 | インストーラが `~/.zshrc` / `~/.claude/settings.json` を直接書き換える。自分で保守したい方針と相性が悪い。 |

### 流用してよい点（MIT。ライセンス表記は残すこと）

- イベント → 状態のマッピング（§4.2）／ debounce（§4.6）／ `claude()` 終了時リセット（§4.2）／ escape sequence の具体形（§4.1）
- **新規に必須で足すもの**: `resolve_tty()`（§4.3）。これが無いと当方環境では動かない。

---

## 3. 要件

### 3.1 機能要件（確定マッピング）

| チャンネル | 割り当て | ON/OFF | 備考 |
|---|---|---|---|
| タブ色 | **Claude の状態**（working/done/permission…） | 可 | TabChroma 同様。色テーマは設定で変更可。 |
| タイトル先頭の絵文字/ラベル | **Claude の状態** | 可 | ⚡実行中 / 💤完了 / 🔴要対応 等。 |
| バッジ（背景の透過文字） | **Claude が書く意味的進捗**（例 `実装中 3/5`） | 可 | §5.4 の仕組みで Claude が更新。OFF 時は何もしない。 |

- **per-tab で独立**（hook が解決した端末＝そのタブにだけ書く）。
- 各機能は**設定ファイルから簡単に ON/OFF・色変更**できること（§5.2）。

### 3.2 非機能要件

- **依存最小**: bash + 標準コマンド（`ps`, `printf`, `base64`）で完結。JSON 解析が必要なら Python 標準ライブラリのみ許容。
- **独立リポジトリ**: dotfiles とは別管理。`install.sh` 単体でセットアップ完結（stow 非依存でも入る）。
- **冪等**: 何度実行しても同じ結果。
- **対象**: macOS + iTerm2 前提。tmux 経由対応は「検討事項」（§4.5）。

---

## 4. 技術的知見（今回の最重要成果）

### 4.1 iTerm2 へ状態を伝える escape sequence

実際に動作確認した形:

```bash
# タブ色を設定（RGB 各 0-255）
printf '\033]6;1;bg;red;brightness;%s\a'   "$R"
printf '\033]6;1;bg;green;brightness;%s\a' "$G"
printf '\033]6;1;bg;blue;brightness;%s\a'  "$B"

# タブ色をリセット
printf '\033]6;1;bg;*;default\a'

# バッジ文字を設定（base64 エンコード必須）
printf '\033]1337;SetBadgeFormat=%s\a' "$(printf '%s' "実装中 3/5" | base64)"
# バッジをクリア
printf '\033]1337;SetBadgeFormat=\a'

# バッジ色（hex。SetBadgeFormat の後に出すこと。format 変更時に色がリセットされるため）
printf '\033]1337;SetColors=badge=%s\a' "$(printf '%02x%02x%02x' "$R" "$G" "$B")"

# タブ/ウィンドウタイトル
printf '\033]0;%s\007' "タイトル文字列"

# ユーザー定義変数（タイトル書式・バッジ・ステータスバーから \(user.NAME) で参照可）
printf '\033]1337;SetUserVar=%s=%s\007' taskProgress "$(printf '%s' "実装中 3/5" | base64)"
```

### 4.2 Claude Code hook イベント → 状態 マッピング

| hook イベント | タイミング | 状態 | 色（参考: TabChroma default） |
|---|---|---|---|
| `SessionStart` | 新規セッション開始 | session.start（リセット） | ― |
| `UserPromptSubmit` | プロンプト送信時 | working | 🔵 (0,100,200) |
| `PreToolUse` | ツール実行直前 | working | 🔵 |
| `PostToolUse` | ツール実行直後 | working | 🔵 |
| `Stop` | 応答完了・入力待ち | done | 🟢 (34,180,80) |
| `PermissionRequest` | 承認要求 | permission | 🔴 (220,60,40) |
| `Notification`（message に permission/approval を含む） | 承認系通知 | permission | 🔴 |

- hook には stdin で JSON が渡る。イベント名は **`hook_event_name`** フィールド（他に `cwd`, `session_id`, `message`、PreToolUse/PostToolUse では `tool_name`/`tool_input` 等）。
- `attention`(橙 255,160,40) は上記マッピングでは自動で出ない。汎用通知で橙を出したい場合は `Notification` の分岐を自分で足す。
- **Claude Code には `SessionEnd` hook が無い**。終了時のリセットは `claude()` シェル関数ラッパーで `command claude "$@"` の後に行う。

### 4.3 ★ 最重要: hook から `/dev/tty` に書けない問題と解決策

**症状**: hook は正しく発火し状態も正しく計算されるのに、タブ色・バッジ・タイトルが一切変わらない。一方、シェルから手動実行する `test` 系コマンドや `claude()` ラッパーの終了時リセットは効く。

**原因**: escape sequence を端末に届かせるには「自分の制御端末」を指す `/dev/tty` に書くのが定石（hook の stdout は Claude Code がキャプチャするため使えない）。ところが **Claude Code は hook を「新しいセッションとして親の端末から切り離して（setsid / detached）」起動している**ため、hook プロセスには**制御端末が無く、`/dev/tty` を開けない**。書き込みが全て黙って捨てられていた。

**証拠（`ps` で実観測）**:

```
PID    PPID   PGID   TTY      STAT   COMMAND
96056  28038  96056  ??       Ss     <Claude Codeが起動した子プロセス(=hookと同じ立場)>
28038  27951  -      ttys045  -      claude            ← claude本体は端末ttys045を保持
27951  12580  -      ttys045  -      -zsh
```

- 子: `TTY=??`（制御端末なし）、`STAT=Ss` の `s`＝**セッションリーダー**、`PGID=自分のPID`＝**新セッション**。`setsid()` 相当が呼ばれた証拠。新セッションには制御端末が無い（OS 仕様）。
- 親 `claude` は `ttys045` を保持。**切り離しは「claude → その子」の間で起き、tmux の有無とは無関係**（非 tmux の iTerm2 でも同症状を確認済み）。

**なぜ Claude Code がそうするのか（推定）**: (1) プロセス隔離と確実な後始末（ツリーごと kill、シグナル巻き込み防止）、(2) TUI 描画の保護（hook を端末に直接描かせず、入出力を stdin/stdout の JSON プロトコルに限定）。

**解決策**: `/dev/tty` が開けないときは、**親プロセスを辿って実際の端末デバイス（例 `/dev/ttys045`）を特定し、そこへ書く**。検証済みコード（CLI・hook 双方で共用すること）:

```bash
# /dev/tty が使えない環境向け: 祖先プロセスの端末デバイスを解決する
resolve_tty() {
  local pid=$PPID tty
  for _ in 1 2 3 4 5 6 7 8; do
    { [ -z "$pid" ] || [ "$pid" = "0" ] || [ "$pid" = "1" ]; } && break
    tty=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
    case "$tty" in
      ttys*)   echo "/dev/$tty";    return 0 ;;
      s[0-9]*) echo "/dev/tty$tty"; return 0 ;;
    esac
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
  done
  return 1
}

# 書き込み先の決定: /dev/tty が書ければそれを、ダメなら解決した端末を使う
if (echo -n "" > /dev/tty) 2>/dev/null; then
  TC_TTY="/dev/tty"
else
  TC_TTY="$(resolve_tty)"
  [ -z "$TC_TTY" ] && TC_TTY="/dev/tty"
fi
# 以降、全ての escape は `> "$TC_TTY"` に書く
```

> これが「素の TabChroma が動かなかった」唯一の致命点。自作版では**最初から組み込む**こと。

### 4.4 端末判定

- 判定は `TERM_PROGRAM = "iTerm.app"`。`Apple_Terminal` はタイトルのみ対応など分岐あり。
- tmux 経由だと `TERM_PROGRAM=tmux` になり判定できないことがある。フォールバック候補: `LC_TERMINAL`（iTerm2 が設定）、`ITERM_SESSION_ID` の有無。

### 4.5 ★ tmux 経由の注意（未解決の検討事項）

- `resolve_tty()` が返すのは **tmux ペインの pty**。そこに iTerm2 固有 escape をそのまま書いても**外側の iTerm2 には透過しない**。
- 透過には **passthrough** が必要: tmux 3.3+ で `set -g allow-passthrough on`、形式 `\033Ptmux;<ESCAPE>\033\\`、内側 escape の **ESC(`\033`) を全て二重化(`\033\033`)**。
- 当面は**非 tmux の iTerm2 を主対象**とし、tmux 対応は段階的に検証する。

### 4.6 debounce

- 同一状態が短時間に連続発火した場合に escape を抑制（TabChroma は既定 2 秒）。状態ファイルに最終状態＋時刻を持って判定。

### 4.7 hook 登録の具体（settings.json リファレンス）

`~/.claude/settings.json`（実ファイル。stow リンクではない）の `hooks` キーに、同一スクリプトを各イベントへ登録する。実際に観測した構造:

```json
{
  "hooks": {
    "SessionStart":      [{ "matcher": "", "hooks": [{ "type": "command", "command": "<ABS_PATH>/bin/cc-tab-badge.sh" }] }],
    "UserPromptSubmit":  [{ "matcher": "", "hooks": [{ "type": "command", "command": "<ABS_PATH>/bin/cc-tab-badge.sh" }] }],
    "PreToolUse":        [{ "matcher": "", "hooks": [{ "type": "command", "command": "<ABS_PATH>/bin/cc-tab-badge.sh" }] }],
    "PostToolUse":       [{ "matcher": "", "hooks": [{ "type": "command", "command": "<ABS_PATH>/bin/cc-tab-badge.sh" }] }],
    "Stop":              [{ "matcher": "", "hooks": [{ "type": "command", "command": "<ABS_PATH>/bin/cc-tab-badge.sh" }] }],
    "Notification":      [{ "matcher": "", "hooks": [{ "type": "command", "command": "<ABS_PATH>/bin/cc-tab-badge.sh" }] }],
    "PermissionRequest": [{ "matcher": "", "hooks": [{ "type": "command", "command": "<ABS_PATH>/bin/cc-tab-badge.sh" }] }]
  }
}
```

- 引数なし＋ stdin が tty でない → hook モードで起動（スクリプト側で `[ -t 0 ]` 判定）。stdin に上記 JSON が来る。
- `install.sh` はこの `hooks` を**既存の他キーを壊さず**マージ追記し、`uninstall.sh` は自分のエントリだけを除去すること（空配列スタブも残さない）。

### 4.8 動作確認レシピ（詰まったらこれ）

「hook が発火しているか／`TERM_PROGRAM` は何か／tty に書けるか／状態は何に解決したか」を一発で取る。hook 本体の入口に**一時デバッグログ**を仕込み、実セッションを1回回してログを読む。

```bash
# hook 処理の最初に挿入（診断後は必ず除去）
{
  echo "=== $(date '+%F %T') ==="
  echo "TERM_PROGRAM=$TERM_PROGRAM TERM=$TERM TMUX=${TMUX:-<unset>}"
  if (echo -n "" > /dev/tty) 2>/dev/null; then echo "/dev/tty: writable"; else echo "/dev/tty: NOT writable"; fi
  echo "TC_TTY=$TC_TTY"; (echo -n "" > "$TC_TTY") 2>/dev/null && echo "TC_TTY: writable" || echo "TC_TTY: NOT writable"
  # event/state は JSON パース後に追記
} >> /tmp/cc-tab-badge-debug.log 2>&1
```

判定早見表:

| ログ | 原因 |
|---|---|
| ファイルが空 | hook が発火していない（settings 登録/セッション再起動を確認） |
| `TC_TTY: writable` で色が変わる | 正常 |
| `/dev/tty: NOT writable` だが `TC_TTY: writable` | 想定どおり（resolve_tty が効いている） |
| `TC_TTY: NOT writable` | tty 解決失敗（tmux 経由＝§4.5、または祖先に端末が無い） |

---

## 5. アーキテクチャ案（自作・独立リポジトリ）

### 5.1 全体像（2系統）

```
[系統A: 状態 → 色・タイトル]  ← hook 駆動（Claude の協力不要）
Claude Code hooks ──stdin JSON──▶ cc-tab-badge.sh (hook mode)
   イベント→状態判定 → debounce → tty 解決 → タブ色/タイトル escape を TC_TTY に書く

[系統B: 進捗 → バッジ]  ← Claude 駆動（意味的進捗）
Claude が節目で実行: cc-tab-badge progress "実装中 3/5"
   → tty 解決 → SetBadgeFormat escape を TC_TTY に書く（badge=off なら no-op）
```

- 系統 A と B は独立。色は状態で自動、バッジは Claude の明示更新。
- `claude()` ラッパー終了時に色・バッジをリセット（`cc-tab-badge reset`）。

### 5.2 ファイルレイアウト案（新リポジトリ）

```
<repo>/
├── README.md
├── DESIGN.md                 # 本書をベースに
├── install.sh                # hooks マージ追記・claude()ラッパー追記・冪等
├── uninstall.sh              # 自分のエントリのみ除去（空スタブも残さない）
├── bin/
│   └── cc-tab-badge.sh        # hook 本体 + CLI（progress/reset/test/status/badge on|off …）
├── config/
│   └── config.json            # 機能 ON/OFF・色テーマ・debounce
└── LICENSE
```

`config/config.json`（例。設定から簡単に切り替え）:

```json
{
  "enabled": true,
  "features": { "tab_color": true, "title": true, "badge": true },
  "debounce_seconds": 2,
  "colors": {
    "working":    { "r": 0,   "g": 100, "b": 200 },
    "done":       { "r": 34,  "g": 180, "b": 80  },
    "permission": { "r": 220, "g": 60,  "b": 40  }
  }
}
```

### 5.3 CLI サブコマンド（案）

| コマンド | 用途 |
|---|---|
| `cc-tab-badge progress "<text>"` | バッジに進捗を表示（badge=off なら no-op）。**Claude が呼ぶ**。 |
| `cc-tab-badge reset` | 色・バッジを消す（`claude()` ラッパー終了時に使用）。 |
| `cc-tab-badge badge on\|off` / `color on\|off` / `title on\|off` | 機能トグル。 |
| `cc-tab-badge test <state>` / `status` | 動作確認。 |
| （引数なし＋ stdin JSON） | hook モード（系統A）。 |

### 5.4 ★ 進捗を Claude に書かせる仕組み（系統B の肝）

- 対象プロジェクトの `CLAUDE.md` に1行指示を置く。例:
  > 作業の節目（ステップ完了時など）に `cc-tab-badge progress "<状態> <n>/<m>"` を実行して進捗バッジを更新すること。
- `cc-tab-badge progress` は §4.3 の `resolve_tty()` を使い、`SetBadgeFormat` escape を端末に直接書く（**Claude の Bash ツールも `/dev/tty` は不可だが resolve_tty は効くことを確認済み**）。
- `config.features.badge=false` のときは何もしない（ON/OFF 要件）。
- 任意で `~/.cache/cc-tab-badge/<session_id>.json` に最終進捗を保存し、hook 側で再アサートしてもよい（消えにくくする）。

---

## 6. 未解決・検討事項（決定後に残るもの）

1. **進捗更新 UX**: `progress` の引数仕様（フリーテキストか `n/m` 構造化か）、Claude にどの粒度で呼ばせるか。
2. **バッジの自動クリア条件**: `Stop`（完了）でバッジを消すか残すか。
3. **tmux passthrough 対応**（§4.5）。
4. **install.sh の冪等な JSON マージ**と、他の既存 hook を壊さない実装。
5. `attention`(橙) を使うか（汎用通知トリガー）。
6. 端末判定のフォールバック（`LC_TERMINAL` 等、§4.4）。

> 決定済みで**もう考えなくてよい**: 種別→色マップ／要対応時の色の復元（タブ色は常に状態のため不要）。

---

## 7. 参考リンク

- [JCPetrelli/TabChroma](https://github.com/JCPetrelli/TabChroma)（MIT。設計の参考元）
- [TabChroma 紹介記事](https://jacopocastellano.com/blog/tab-chroma-iterm2-claude-code/)
- [JasperSui/claude-code-iterm2-tab-status](https://github.com/JasperSui/claude-code-iterm2-tab-status)
- [iTerm2 Badges for Claude Code (dreamiurg.net)](https://dreamiurg.net/2026/02/08/iterm2-badges-for-claude-code-sessions.html)
- [jonathaneunice/iterm2-tab-set](https://github.com/jonathaneunice/iterm2-tab-set)
- [iTerm2 Badges Documentation](https://iterm2.com/3.0/documentation-badges.html)
- [iTerm2 Proprietary Escape Codes](https://iterm2.com/3.0/documentation-escape-codes.html)
- [iTerm2 Variables Documentation](https://iterm2.com/documentation-variables.html)
- 広域事前調査: [`iterm2-claude-code-tab-status-research.md`](./iterm2-claude-code-tab-status-research.md)

---

## 8. 現環境の状態（クリーンアップ済み）

- TabChroma は**アンインストール済み**。`~/.claude/hooks/tab-chroma/`・slash コマンド（`tab-chroma*`, `badge-on/off`）・補完・`settings.json` の hook 登録・`~/.zshrc` の alias/`claude()` ラッパーをすべて除去済み。`settings.json.bak` のバックアップのみ残置（不要なら削除可）。
- 一時デバッグログ `/tmp/tab-chroma-debug.log` は削除済み。
- **新リポジトリは別ディレクトリ・別 Claude セッションで作成予定**。本書と `iterm2-claude-code-tab-status-research.md` を読み込ませれば、§0 の確定事項に沿って実装に入れる状態。
