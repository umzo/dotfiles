# iTerm2 × Claude Code タブ状態表示 調査レポート

調査日: 2026-06-06

## 背景・目的 (Why)

- タブごとに Claude Code が現在のタスク進捗を持ち、**iTerm2 のタブを見るだけで進捗・状態が分かる**仕組みを作りたい。
- 当初案: タブのホバーで進捗を表示 → iTerm2 にホバーツールチップをカスタムする API は無いため断念。
- 代替として **バッジ（ターミナル背景の大きい透過文字）** で進捗を表示する方向に決定。
- さらに「タスク種別ごとにタブ色を手動で色分けする」既存運用を**維持したまま**、Claude の状態表示も両立させたい。

## iTerm2 の拡張・表示チャンネル

iTerm2 に「プラグイン」という名前の仕組みは無いが、以下の拡張手段がある。

- **Python API**（公式の事実上のプラグイン基盤。ステータスバーコンポーネント等を作れる）
- **AppleScript**（簡易自動化）
- **Triggers / Smart Selection / Dynamic Profiles**（設定ベース）
- **proprietary escape codes**（`SetBadgeFormat`, `SetUserVar` など）

同時に使える独立した視覚チャンネル:

| チャンネル | 性質 | 割り当て候補 |
|---|---|---|
| タブ色 | 常時・一目で識別 | タスク種別（既存の手動運用） |
| タイトル先頭の絵文字/プレフィックス | 軽量・状態表現向き | Claude の状態（⚡実行中 / 💤完了 / 🔴要対応） |
| バッジ（背景の大きい透過文字） | 情報量多め | タスク進捗テキスト（state.json 由来） |
| 点滅・一時的な色変化 | 注意喚起 | 「要対応」のときだけ |

→ **タスク種別とClaudeの状態を別チャンネルに割り当てれば衝突しない。**

### 関連 escape sequence

```bash
# ユーザー定義変数をセット（base64）
printf '\033]1337;SetUserVar=%s=%s\007' taskProgress "$(echo -n "実装中 3/5" | base64)"

# バッジをセット（base64）
printf '\033]1337;SetBadgeFormat=%s\007' "$(printf '%s' "実装中 3/5" | base64)"

# バッジをクリア
printf '\033]1337;SetBadgeFormat=\007'
```

セットした変数は `\(user.taskProgress)` でタイトル書式・バッジ・ステータスバーから参照可能。

## 既存ツール比較（バッジ観点）

| ツール | 仕組み | バッジ利用 | 任意の進捗テキスト | 評価 |
|---|---|---|---|---|
| **TabChroma** (JCPetrelli/TabChroma) | hook プラグイン（7イベント）。escape を `/dev/tty` に書く。状態ファイルは `~/.claude/hooks/tab-chroma/` | ◯（プロジェクト名＋状態ラベルを透過表示。デフォルト無効） | △（状態ラベルのみ。テキストは固定で変更不可） | 状態表示の土台が完成。導入が容易 |
| **JasperSui/claude-code-iterm2-tab-status** | hook → JSONシグナルファイル → iTerm2アダプタ。TTYでタブ特定 | △（「要対応」状態のみバッジ「⚠️ Needs input」） | △（subtitle に prompt 抜粋程度） | TTY特定・シグナルファイル設計が参考 |
| **dreamiurg のバッジ手法** | `.zshrc` で `claude` をラップし `SetBadgeFormat` を直接 printf | ◯（リポジトリ名固定） | ✗（静的・更新不可） | 最小実装の見本 |
| **jonathaneunice/iterm2-tab-set** | タブ色/タイトル/バッジ設定の汎用CLI | ◯ | ◯（任意テキスト可） | Claude連携なし。バッジ書き込み部品として利用可 |

### 結論

- **「バッジに任意の進捗テキストをライブ表示」をそのまま満たす既存ツールは無い。**
- 必要な技術要素（hook → `/dev/tty` に escape → TTYでタブ特定）は各ツールが実装済み。
- まず TabChroma で状態表示を導入し、進捗テキストバッジは後から自作で足す二段構えが現実的。

## 採用方針（確定マッピング）

```
タブ色       = タスク種別        （手動設定を維持。要対応時のみ一時上書き→復元）
タイトル絵文字 = Claudeの状態     ⚡実行中 / 💤完了 / 🔴要対応
バッジ       = 進捗テキスト        state.json の progress（例: "実装中 3/5"）※将来の自作部分
点滅/一時色  = 要対応のときだけ     終わったらタスク色へ復元
```

設計上の決定事項:

- タスク種別ごとのタブ色は **手動で都度設定**。
- 「要対応」時はタブ色を **一時上書きしてよい**（解消後にタスク色へ復元）。
- **state.json に種別も書く**（`種別 → 色` 対応表を持てば復元が確実。将来は色付与の自動化も可能）。
- state.json スキーマ案: `{ "task_type": "feature", "state": "running", "progress": "実装中 3/5" }`

## TabChroma 導入ガイド

リポジトリ: <https://github.com/JCPetrelli/TabChroma>（MIT、Python標準ライブラリ＋bashのみ、依存なし）
要件: macOS + iTerm2 + Claude Code + Python3 + **zsh**

### インストール

```bash
curl -fsSL https://raw.githubusercontent.com/JCPetrelli/TabChroma/main/install.sh | bash
```

インストーラがやること:

- `~/.claude/settings.json` に hook を登録
- `~/.zshrc` に alias と `claude()` ラッパー関数を追加（終了時に `tab-chroma reset` を呼ぶ。SessionEnd hook が無いための対策）
- `~/.claude/hooks/tab-chroma/` に本体・設定・状態ファイルを配置

動作確認:

```bash
tab-chroma test working
tab-chroma test permission
tab-chroma reset
```

Homebrew 版:

```bash
brew tap JCPetrelli/tab-chroma https://github.com/JCPetrelli/TabChroma
brew install tab-chroma
tab-chroma install
```

### カスタマイズ性

設定ファイル `~/.claude/hooks/tab-chroma/config.json`:

```json
{
  "active_theme": "default",
  "enabled": true,
  "features": { "tab_color": true, "badge": false, "title": true },
  "debounce_seconds": 2,
  "theme_rotation": [],
  "theme_rotation_mode": "off"
}
```

機能ごとに個別 ON/OFF できる:

| 操作 | コマンド |
|---|---|
| タブ色変更 ON/OFF | `tab-chroma color on\|off` |
| バッジ ON/OFF | `tab-chroma badge on\|off` |
| タイトル更新 ON/OFF | `tab-chroma title on\|off` |
| 一時停止/再開 | `tab-chroma pause` / `resume` / `toggle` |
| テーマ切替 | `tab-chroma theme use <name>` / `theme next` / `theme list` / `theme preview` |
| 状態テスト | `tab-chroma test <working\|done\|attention\|permission>` |
| リセット | `tab-chroma reset` |
| アンインストール | `tab-chroma uninstall` |

状態は5種類: working(青) / done(緑) / attention(橙) / permission(赤) / session.start(リセット)。

バンドルテーマ: default, ocean, neon, pastel, solarized, dracula。

カスタムテーマ `~/.claude/hooks/tab-chroma/themes/<name>/theme.json`:

```json
{
  "schema_version": "1.0",
  "name": "mytheme",
  "display_name": "My Theme",
  "states": {
    "session.start": { "action": "reset", "label": "Session started" },
    "working":    { "r": 0,   "g": 100, "b": 200, "label": "Working" },
    "done":       { "r": 34,  "g": 180, "b": 80,  "label": "Done" },
    "attention":  { "r": 255, "g": 160, "b": 40,  "label": "Attention" },
    "permission": { "r": 220, "g": 60,  "b": 40,  "label": "Permission" }
  }
}
```

## 導入時の注意点（手動タスク色運用との両立）

### ⚠️ 1. タブ色は OFF にする

TabChroma の `tab_color` は状態に応じてタブ色を上書きするため、手動のタスク色と衝突する。**色機能を切り、`badge` + `title` だけ使う**。

```bash
tab-chroma color off
tab-chroma badge on
tab-chroma title on
```

### ⚠️ 2. `claude()` ラッパーの `reset` がタスク色を消す

ラッパーは終了時に無条件で `tab-chroma reset`（タブ色をデフォルトに戻す）を呼ぶ。color off でも reset は色を消すため、Claude を抜けるたびに手動タスク色がリセットされる恐れ。**`.zshrc` のラッパーから reset を外す/タイトル・バッジのみリセットに変える調整**を導入後に入れる。

### ⚠️ 3. バッジ文字はカスタム不可

TabChroma のバッジは「プロジェクト名 / 状態ラベル」固定でテキスト変更不可。**state.json の進捗テキスト表示は TabChroma 単体では不可**。まず状態表示の感触を掴み、進捗バッジは後で自作で足す。

### dotfiles 管理上の補足

インストーラは `~/.zshrc` と `~/.claude/settings.json`（どちらも stow でリポジトリへのシンボリックリンク）に追記するため、書き込みはリポジトリ本体に反映される。導入後に `git diff` を確認してコミットすれば dotfiles に取り込める。`config.json` やカスタムテーマも stow 管理に加えられる。

## 次のアクション候補

1. TabChroma をインストール
2. `tab-chroma color off` / `badge on` / `title on` に設定（手動タスク色と衝突回避）
3. `.zshrc` ラッパーの `reset` 調整
4. `git diff` 確認 → dotfiles へコミット
5. （将来）state.json の進捗テキストをバッジ表示する自作 hook を追加

## 参考リンク

- [JCPetrelli/TabChroma](https://github.com/JCPetrelli/TabChroma)
- [TabChroma 紹介記事 (jacopocastellano.com)](https://jacopocastellano.com/blog/tab-chroma-iterm2-claude-code/)
- [JasperSui/claude-code-iterm2-tab-status](https://github.com/JasperSui/claude-code-iterm2-tab-status)
- [iTerm2 Badges for Claude Code (dreamiurg.net)](https://dreamiurg.net/2026/02/08/iterm2-badges-for-claude-code-sessions.html)
- [jonathaneunice/iterm2-tab-set](https://github.com/jonathaneunice/iterm2-tab-set)
- [iTerm2 Badges Documentation](https://iterm2.com/3.0/documentation-badges.html)
- [iTerm2 Proprietary Escape Codes](https://iterm2.com/3.0/documentation-escape-codes.html)
- [iTerm2 Variables Documentation](https://iterm2.com/documentation-variables.html)
