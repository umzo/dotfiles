# dotfiles

macOS/Linux環境のdotfiles管理用リポジトリ。GNU Stowを使用してシンボリックリンク方式で設定ファイルを管理。

## Setup

```bash
git clone https://github.com/YOUR_USERNAME/dotfiles.git ~/dotfiles
cd ~/dotfiles
chmod +x setup.sh
./setup.sh
```

## 初回セットアップ（手動）

### 開発用APFSボリュームの作成

大文字/小文字を区別するAPFSボリュームを作成する：

**ディスクユーティリティを使用：**
1. ディスクユーティリティを開く
2. コンテナ（例: "Macintosh HD"）を選択
3. 「+」をクリックしてボリュームを追加
4. 名前: `Develop`
5. フォーマット: APFS（大文字/小文字を区別）
6. 暗号化: なし

**ターミナルを使用：**
```bash
# ディスク識別子を確認
diskutil list

# ボリュームを作成（disk3は環境に合わせて変更）
diskutil apfs addVolume disk3 "Case-sensitive APFS" Develop
```

ボリュームは `/Volumes/Develop` にマウントされる。

### iTerm2のCtrl+Y（ホットキー）を有効化

iTerm2のホットキー `Ctrl+Y` を使うには、iTerm2に入力監視を許可する必要がある：

1. ** → システム設定 → プライバシーとセキュリティ** を開く
2. **入力監視** を選ぶ
3. 一覧に iTerm があればスイッチをオンにする。なければ次の操作をする
   - 下の **＋** を押し、**アプリケーション → iTerm** を選んで **開く** を押す
   - Touch ID かパスワードで認証する
   - 追加された iTerm のスイッチをオンにする

ホットキーが効かなくなったら、パスワード欄などで「安全な入力」を有効にしたままのアプリが原因の可能性がある。次のコマンドでそのアプリのPIDが分かる：

```bash
ioreg -l -w 0 | grep -o '"kCGSSessionSecureInputPID"=[0-9]*' | sort -u
```

### GhosttyのCtrl+Y（表示/非表示の切り替え）を有効化

Ghosttyでは `Ctrl+Y` にウィンドウ全体の表示/非表示を割り当てている（`ghostty/.config/ghostty/config` の `keybind = global:ctrl+y=toggle_visibility`）。他のアプリを使っている時にも効かせるため、「デバイスの制御とデータへのアクセス」の許可が必要：

1. Ghosttyを起動する（`global:` のキー設定があると、起動時にGhosttyがこの許可を求める）
2. ダイアログが出たら「システム設定を開く」を押す
3. ** → システム設定 → プライバシーとセキュリティ → デバイスの制御とデータへのアクセス** で Ghostty のスイッチをオンにする
   - 一覧に Ghostty がなければ、下の **＋** を押し、**アプリケーション → Ghostty** を選んで追加し、スイッチをオンにする
   - Touch ID かパスワードで認証する
4. Ghosttyを終了して起動し直す

iTerm2と並行で使う間は、両方が `Ctrl+Y` を取り合う。どちらか片方のホットキーを無効にしておく。

設定を変えたら `ghostty +validate-config` で誤りがないか確認し、Ghostty上で `Cmd+Shift+,` を押すと再読み込みされる。

## Structure

```
dotfiles/
├── setup.sh              # セットアップスクリプト
├── macos.sh              # macOS設定スクリプト
├── Brewfile              # Homebrewパッケージ
├── zsh/
│   ├── .zshrc
│   └── .zshrc.local.example
├── git/
│   ├── .gitconfig
│   └── .gitconfig.local.example
├── nvim/                 # Neovim設定 (LazyVim)
│   └── .config/nvim/
│       ├── init.lua
│       └── lua/
│           ├── config/
│           └── plugins/
├── tmux/
│   └── .tmux.conf
├── lazygit/              # lazygit設定
│   └── .config/lazygit/
│       ├── config.yml
│       └── herdr.yml     # herdr の中だけ重ねて読む設定
├── yazi/                 # Yaziファイルマネージャー設定
│   └── .config/yazi/
│       └── keymap.toml
├── mise/                 # miseランタイムマネージャー設定
│   └── .config/mise/
│       └── config.toml
├── starship/             # Starshipプロンプト設定
│   └── .config/starship.toml
├── sheldon/              # Zshプラグインマネージャー設定
│   └── .config/sheldon/
│       └── plugins.toml
├── ghostty/              # Ghostty設定
│   └── .config/ghostty/
│       └── config
├── iterm2/               # iTerm2設定
│   └── .config/iterm2/
│       └── com.googlecode.iterm2.plist
├── bat/                  # bat設定
│   └── .config/bat/
│       └── config
├── claude/               # Claude Code設定
│   └── .claude/
│       ├── CLAUDE.md                 # 公開するグローバル指示
│       ├── CLAUDE.local.md.example   # 非公開の指示のテンプレート
│       └── statusline.sh
├── takt/                 # taktグローバル設定（workflows/personas）
│   └── .takt/
│       ├── workflows/
│       └── personas/
└── herdr/                # herdr（AIエージェント向けターミナルマネージャ）設定
    └── .config/herdr/
        └── config.toml
```

## Local Settings

以下のファイルは `.gitignore` に含まれており、各マシンで個別に設定：

- `~/.zshrc.local` - トークン等の秘密情報
- `~/.gitconfig.local` - ユーザー名・メールアドレス
- `~/.claude/CLAUDE.local.md` - 公開したくない Claude Code のグローバル指示

## Homebrew Packages

| カテゴリ | パッケージ |
|---------|-----------|
| CLI Tools | git, neovim, ripgrep, fd, fzf, tree-sitter, colordiff, jq, yq, eza, bat, wget, tmux, btop, direnv, starship, macism |
| Runtime Manager | mise |
| Development | gh (GitHub CLI), git-lfs, lazygit |
| File Manager | yazi, zoxide |
| Plugin Manager | sheldon |
| Browsers | google-chrome, microsoft-edge |
| Utilities | defaultbrowser, raycast |
| Applications | docker, zed, slack |
| Terminal | ghostty, iterm2 |
| Fonts | font-hack-nerd-font |

---

## Custom Keybindings & Settings

### Zsh

#### Aliases

| Alias | コマンド | 説明 |
|-------|---------|------|
| `vi` | `nvim` | Neovimを起動 |
| `c` | `cursor` | Cursorエディタを起動 |
| `diff` | `colordiff -u` | カラー差分表示 |
| `y` | `yazi` + 環境変数設定 | Yaziを起動（開始ディレクトリを記憶） |
| `ls` | `eza --icons` | モダンなls（アイコン付き） |
| `ll` | `eza -l --git --icons` | 詳細表示 + Git状態 |
| `la` | `eza -la --git --icons` | 隠しファイル含む詳細表示 |
| `lt` | `eza --tree --level=2 --icons` | ツリー表示（2階層） |
| `cat` | `bat --paging=never` | シンタックスハイライト付きcat |
| `catp` | `bat` | ページャー付きbat |

#### Safety Functions

危険な操作を防ぐための保護機能：

| 関数 | 説明 |
|------|------|
| `terraform apply/destroy/import/state/taint/untaint` | 無効化（Terraform Cloud使用を推奨） |
| `git push -f` | 実行前に確認プロンプトを表示 |

#### Sheldon Plugins

| プラグイン | 説明 |
|-----------|------|
| zsh-autosuggestions | コマンド自動補完候補の表示 |
| fast-syntax-highlighting | シンタックスハイライト |

**zsh-autosuggestions キーバインド:**

| キー | 動作 |
|------|------|
| `→` (右矢印) | サジェスト全体を補完 |
| `Ctrl+F` | 単語単位で補完（空白または`/`区切り） |

#### direnv

ディレクトリごとの環境変数管理。`.envrc` ファイルで環境変数を自動設定。

```bash
# プロジェクトで使用
echo 'export API_KEY="xxx"' > .envrc
direnv allow
```

---

### tmux

#### Prefix Key

デフォルトの `C-b` を `C-q` に変更。

#### Keybindings

| キー | 動作 |
|------|------|
| `C-q \|` | ペインを縦分割 |
| `C-q -` | ペインを横分割 |
| `C-q h/j/k/l` | ペイン間をVim風に移動 |
| マウスドラッグ | テキスト選択＆コピー（pbcopy） |

#### Settings

- viモード有効
- マウス操作有効
- ステータスバー: 上部・中央寄せ
- エスケープ待ち時間: 0ms

#### dev-tmux

開発用のtmuxセッションを起動するコマンド。

```bash
dev-tmux <session-name> [directory]
```

```
+---------+---------+
| lazygit |  yazi   |
+---------+---------+
|    AI agent       |
+-------------------+
```

既存セッションがあればアタッチ。

下段のAIエージェントは `~/.zshrc.local` の `DEV_AI_AGENT` で切り替え可能（デフォルト: `claude`）。

```bash
# ~/.zshrc.local
export DEV_AI_AGENT="codex"   # OpenAI Codex
export DEV_AI_AGENT="claude"  # Claude Code（デフォルト）
```

---

### Git

#### Settings

- デフォルトブランチ: `main`
- エディタ: `nvim`
- push.default: `current`

#### パフォーマンス設定

大規模リポジトリ向けにGitのパフォーマンス設定を有効化済み：

| 設定 | 効果 |
|------|------|
| `core.fsmonitor = true` | FSEventsによるファイル変更の高速検出（macOS + Git 2.37+） |
| `core.untrackedcache = true` | untrackedファイルのキャッシュで `git status` 高速化 |
| `fetch.writeCommitGraph = true` | fetch時にcommit-graphを自動更新 |

**大規模リポジトリでの一回限りの最適化（手動実行）:**

```bash
# loose objectsの統合（ディスク・検索効率の改善）
git gc --aggressive

# commit-graphの構築（git log / merge-base の高速化）
git commit-graph write --reachable --changed-paths

# 継続的な自動最適化のスケジュール登録
git maintenance start
```

#### git-lfs

大きなバイナリファイル（画像・動画・アーカイブ・モデルファイル等）を
Git本体から切り離して管理するための拡張。

セットアップは `./setup.sh` に組み込み済み：

1. Brewfileで `git-lfs` をインストール
2. `git/.gitconfig` の `[filter "lfs"]` でフィルタ設定を管理
3. `ensure_git_lfs`（`lib/common.sh`）でフィルタ未設定時のみ `git lfs install --skip-repo` を実行

`~/.gitconfig` がstowのシンボリックリンクの場合、`git lfs install` は
リポジトリ内のファイルを書き換えてしまう。それを避けるためフィルタ設定は
最初から `git/.gitconfig` にコミットしてあり、`ensure_git_lfs` は
設定済みを検知して初期化をスキップする。

> 既存の `~/.gitconfig` があってstowがスキップされたマシンでは、
> `git/.gitconfig` は適用されないため `git lfs install` が実行され、
> 実ファイルの `~/.gitconfig` にフィルタ設定が書き込まれる。

| 設定 | 効果 |
|------|------|
| `filter.lfs.process = git-lfs filter-process` | clean/smudgeを一括処理して高速化 |
| `filter.lfs.required = true` | git-lfs未インストール時にチェックアウトを中断（ポインタファイルの混入防止） |

**各リポジトリでの使い方:**

```bash
# 拡張子単位で追跡（.gitattributes が作成/更新される）
git lfs track "*.psd"
git lfs track "*.mp4"

# .gitattributes は必ずコミットする
git add .gitattributes
git commit -m "chore: track large files with git-lfs"

# 追跡対象の確認
git lfs track          # パターン一覧
git lfs ls-files       # LFS管理下のファイル一覧
git lfs status
```

**既存リポジトリをcloneする場合:**

```bash
# LFSオブジェクトを含めて取得（filter設定済みなら自動）
git clone <url>

# ポインタファイルのままになっている場合
git lfs pull
```

> このdotfilesリポジトリ自体はLFS追跡対象を持たない（最大ファイルがiTerm2のplistで76KB程度のため）。

---

### lazygit

#### パフォーマンス設定

大規模リポジトリ（多数のworktree、220K+ objects等）でのCPU負荷を軽減する設定：

| 設定 | 値 | 効果 |
|------|-----|------|
| `git.autoFetch` | `false` | バックグラウンドfetchを無効化（手動で `f` キー） |
| `git.fetchAll` | `false` | fetch時に `--all` を使わない |
| `git.log.order` | `"default"` | topo-order → defaultでコミットログ表示を高速化 |
| `refresher.refreshInterval` | `30` | ファイル変更検出間隔を10秒→30秒に |
| `refresher.fetchInterval` | `300` | fetch間隔を60秒→300秒に |

#### Custom Commands

| キー | コンテキスト | 動作 |
|------|------------|------|
| `b` | files | Markdownプレビュー（mdpreview） |

#### herdr の中での編集

herdr の pane では、`e` で開くファイルを右に分割した pane の nvim で開く。nvim を終了すると、その pane も閉じる。

lazygit の中で nvim を開くと、nvim から戻ったあと herdr の pane が空白になるため（[herdr#5123](https://github.com/herdrdev/herdr/issues/5123)）。lazygit が画面を止めずに、`bin/.local/bin/herdr-nvim-pane` で別の pane に nvim を開く。

zshrc が `TERM_PROGRAM=herdr` のときだけ `LG_CONFIG_FILE` に `herdr.yml` を追加し、`config.yml` に重ねて読ませる。herdr の外では、今までどおり lazygit の中で nvim を開く。

コミットメッセージの編集など、lazygit が編集の終わりを待つ操作は対象外で、今までどおり空白になる。

---

### Neovim (LazyVim)

[LazyVim](https://www.lazyvim.org/) ベースの設定。

#### Options

| オプション | 値 | 説明 |
|-----------|-----|------|
| tabstop/shiftwidth | 2 | インデント幅 |
| relativenumber | true | 相対行番号 |
| scrolloff | 8 | カーソル上下に常に8行表示 |
| clipboard | unnamedplus | システムクリップボードと共有 |
| undofile | true | アンドゥの永続化 |
| wrap | false | 行の折り返しなし |

#### Custom Keymaps

| キー | モード | 動作 |
|------|-------|------|
| `C-j` | i | Insertモードを抜ける（ESC） |
| `C-s` | n/i | ファイル保存 |
| `<leader>-` | n | 水平分割 |
| `<leader>\|` | n | 垂直分割 |
| `S-h` / `S-l` | n | 前/次のバッファ |
| `<leader>tt` | n | ターミナルを開く |
| `<leader>mp` | n | Markdownプレビュー (Previm) |
| `Esc Esc` | t | ターミナルモードを抜ける |
| `Esc` | n | 検索ハイライトをクリア |

#### LSP / Formatters

初回起動時に自動インストールされる：

**LSP:**
- typescript-language-server
- tailwindcss-language-server
- gopls
- lua-language-server

**Linter / Formatter:**
- eslint_d
- prettierd
- stylua

追加は `:Mason` から。

#### Editor Settings

- neo-tree: 隠しファイル表示、node_modules/.git非表示
- telescope: node_modules, .git/, dist/, build/を除外
- which-key: 遅延300ms
- flash.nvim: `s` + 2文字で画面内の任意の位置にジャンプ、`S` でTreesitterノード単位の選択
- im-select.nvim + macism: Insertモードを抜けると自動で英数(ABC)に切り替え

---

### Yazi

#### Custom Keymaps

| キー | 動作 |
|------|------|
| `c r` | 開始ディレクトリからの相対パスをコピー |
| `g s` | 開始ディレクトリに戻る |

`y` 関数で起動すると、開始ディレクトリが `$YAZI_START_DIR` に設定される。

---

### Starship

カスタムプロンプト設定：

- パワーライン風デザイン
- 表示項目: ディレクトリ、Gitブランチ/ステータス、Node.js/Rust/Go/PHP、時刻
- 成功時プロンプト: `><((°>` (魚)
- エラー時プロンプト: `>++°>` (骨)

---

### mise

#### Settings

- 信頼済みパス: `/Volumes/Develop`, `~/dotfiles`
- グローバルNode.js: v24

---

### bat

catの代替。シンタックスハイライト付きでファイルを表示。

#### Settings

| 設定 | 値 |
|------|-----|
| テーマ | Catppuccin Mocha |
| スタイル | 行番号、Git変更、ヘッダー表示 |

テーマ一覧: `bat --list-themes`

---

### Claude Code

#### グローバル指示（CLAUDE.md）

全プロジェクトで読み込まれる指示を、公開と非公開の2つのファイルに分ける。

| ファイル | 管理 | 内容 |
|------|------|------|
| `~/.claude/CLAUDE.md` | dotfiles（GitHub で公開） | 公開してよい指示 |
| `~/.claude/CLAUDE.local.md` | 各マシン（git 管理外） | 公開したくない指示 |

`CLAUDE.md` の末尾の `@~/.claude/CLAUDE.local.md` の行で、非公開の指示を読み込む。`CLAUDE.local.md` は、ない場合だけ `setup.sh` がテンプレートから作る。

既存の `~/.claude/CLAUDE.md` があると、stow が衝突して `claude` パッケージ全体を SKIP する。その場合は次のように移行する。

```bash
mv ~/.claude/CLAUDE.md ~/.claude/CLAUDE.md.bak
cd ~/dotfiles && stow claude
# CLAUDE.md.bak の非公開の指示を ~/.claude/CLAUDE.local.md へ移す
```

#### StatusLine

水族館テーマのカスタムステータスライン。

```
🐟 Opus 4.6 ∙ 🏷  dotfiles  ○○○○○○○●●● 70%
🐙 dotfiles(master)  💰 $0.12  ⏱ 3m42s
```

| 要素 | 説明 |
|------|------|
| 🐟 モデル名 | 使用中のClaudeモデル |
| 🏷 フォルダ名 | 現在のワーキングディレクトリ |
| ○●バー | コンテキスト残量（○=残り、●=消費済み） |
| 🐙 リポジトリ(ブランチ) | Gitリポジトリ名とブランチ（アイコンカスタマイズ可） |
| 💰 コスト | セッションの累計コスト |
| ⏱ 経過時間 | セッションの経過時間 |

#### リポジトリアイコンのカスタマイズ

`~/.claude/statusline_icons.conf` でリポジトリ名ごとにアイコンを設定できる（デフォルト: 🐙）。

```conf
# format: repo_name=icon
dotfiles=⚙️
api-server=🚀
frontend=🎨
```

---

### takt

[takt](https://github.com/nrslib/takt) のリポジトリ非依存な共通定義（汎用ワークフロー / ペルソナ）を dotfiles で管理する。

#### 解決順

```
.takt/workflows/        # リポジトリローカル
↓
~/.takt/workflows/      # ← dotfiles で管理（このリポジトリ）
↓
builtins                # takt 同梱
```

#### 管理対象

| パス | 役割 |
|------|------|
| `~/.takt/workflows/` | 汎用ワークフロー YAML（tool-research など） |
| `~/.takt/personas/` | カスタムペルソナ Markdown |
| `~/.takt/facets/instructions/` | カスタム instruction Markdown |
| `~/.takt/facets/knowledge/` | カスタム knowledge Markdown |
| `~/.takt/facets/output-contracts/` | カスタム output contract Markdown |

`~/.takt/config.yaml`（provider / model / language）はマシンごとに変えたい個人設定なので dotfiles 管理外。

#### 同梱ワークフロー

| 名称 | 用途 |
|------|------|
| `tool-research` | ツール/ライブラリ調査（概要/比較/事例/導入/リスク/運用の6観点で整理） |

`tool-research` の出力は `{report_dir}/tool-research-report.md`（固定名）と `{report_dir}/tool-research-{tool-slug}-{YYYY-MM-DD}.md`（識別名コピー）の2系統。集約用は識別名側を使う。

#### 追加方法

```bash
# 例: 共通の research ワークフローを追加
vi ~/dotfiles/takt/.takt/workflows/research.yaml
git -C ~/dotfiles add takt && git -C ~/dotfiles commit -m "feat(takt): add research workflow"
```

stow の folding によりディレクトリごとリンクされているので、新しいファイルを置けば即 `~/.takt/workflows/<name>.yaml` から見える。

---

### herdr

[herdr](https://herdr.dev) は AI コーディングエージェント向けのターミナルワークスペースマネージャ（tmux 風の多重化 + エージェント状態表示）。キーバインドやテーマの設定を dotfiles で管理する。

```
~/.config/herdr/
├── config.toml     # ← dotfiles で管理（このリポジトリ）
├── herdr*.log      # ログ（管理外 / .gitignore）
└── herdr.sock      # ソケット（管理外 / .gitignore）
```

`~/.config/herdr/` にはログやソケットも同居するため、stow はディレクトリごとではなく `config.toml` のみをファイル単位でリンクする。ログ・ソケット類は `.gitignore` で除外している。

デフォルト設定の全出力は `herdr --default-config`。設定変更後は稼働中サーバーに `herdr server reload-config` で即反映できる（例: prefix を `ctrl+q` に変更）。

```bash
vi ~/dotfiles/herdr/.config/herdr/config.toml
herdr server reload-config
```

#### プラグイン

プラグインは stow せず、`herdr-plugins/` に置いて `herdr plugin link` で登録する。setup.sh が登録する。

| プラグイン | 内容 |
|---|---|
| `herdr-plugins/open-file-link` | ペイン内のファイルパスを Ctrl-click すると、macOS の既定アプリ（`open`）で開く |

`open-file-link` は `file://` リンクと、`/` か `~/` で始まるパスを対象にする。末尾の `:行:列` は外して開く。クリックの記録は `~/.local/state/herdr/plugins/local.open-file-link/open-file-link.log` に残る。

```bash
herdr plugin list       # 登録状況
herdr plugin log list   # 実行ログ
```

---

### macOS Settings

`macos.sh` でシステム設定を自動適用。

```bash
./macos.sh
```

#### 設定内容

| カテゴリ | 設定 |
|---------|------|
| Finder | 隠しファイル表示、拡張子表示、パスバー、ステータスバー |
| Dock | 自動非表示、アニメーション無効、Mission Control高速化、Spaces固定 |
| Keyboard | リピート速度最速、リピート開始最短 |
| Text Input | 自動大文字・スマートダッシュ・スマートクォート・自動修正を無効化 |
| Screenshot | デスクトップ保存、PNG形式、影なし |
| Accessibility | 視差効果を減らす |

---

## Commands

```bash
# セットアップ（全て実行）
./setup.sh

# macOS設定のみ適用
./macos.sh

# Homebrewパッケージ更新
brew bundle --file=~/dotfiles/Brewfile

# Neovim LSP管理
nvim → :Mason

# 設定変更後の反映
source ~/.zshrc

# 特定パッケージのアンリンク
stow -d ~/dotfiles -t "$HOME" -D パッケージ名
```

## Troubleshooting

### nvim初回起動でエラー

Masonの並列インストール競合。2回目の起動で解消される。

### stowでコンフリクトエラー

既存ファイルがある場合に発生。手動で削除またはバックアップしてから再実行。

```bash
# 既存ファイルを確認
ls -la ~/.zshrc

# バックアップして削除
mv ~/.zshrc ~/.zshrc.bak

# 再実行
./setup.sh
```

### シンボリックリンクが切れた

```bash
ls -la ~/.zshrc  # リンク先を確認
./setup.sh       # 再実行
```

### .localファイルを誤ってコミットした

```bash
git rm --cached <file>
# .gitignoreに追加されているか確認
```
