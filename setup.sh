#!/bin/bash
set -e

source "$(cd "$(dirname "$0")" && pwd)/lib/common.sh"

echo "Setting up dotfiles..."

# ----------------------------------------
# Sudo認証（最初に1回だけ）
# ----------------------------------------
setup_sudo

# ----------------------------------------
# Install Homebrew (macOS)
# ----------------------------------------
ensure_homebrew

# ----------------------------------------
# Install stow
# ----------------------------------------
ensure_stow

# ----------------------------------------
# Install tmux
# ----------------------------------------
ensure_tmux

# ----------------------------------------
# Stow packages
# ----------------------------------------
PACKAGES=(zsh git nvim yazi mise tmux starship ghostty iterm2 sheldon bat bin wtf lazygit claude takt herdr)

stow_packages "${PACKAGES[@]}"

# ----------------------------------------
# Local config files (not managed by stow)
# ----------------------------------------
echo "Setting up local config files..."

if [ ! -f "$HOME/.zshrc.local" ]; then
  cp "$DOTFILES_DIR/zsh/.zshrc.local.example" "$HOME/.zshrc.local"
  echo "  Created ~/.zshrc.local - Please edit with your tokens"
else
  echo "  [SKIP] ~/.zshrc.local already exists"
fi

if [ ! -f "$HOME/.gitconfig.local" ]; then
  cp "$DOTFILES_DIR/git/.gitconfig.local.example" "$HOME/.gitconfig.local"
  echo "  Created ~/.gitconfig.local - Please edit with your info"
else
  echo "  [SKIP] ~/.gitconfig.local already exists"
fi

if [ ! -f "$HOME/.claude/CLAUDE.local.md" ]; then
  mkdir -p "$HOME/.claude"
  cp "$DOTFILES_DIR/claude/.claude/CLAUDE.local.md.example" "$HOME/.claude/CLAUDE.local.md"
  echo "  Created ~/.claude/CLAUDE.local.md - Put private Claude instructions here"
else
  echo "  [SKIP] ~/.claude/CLAUDE.local.md already exists"
fi

if [ ! -f "$HOME/.config/wtf/config.yml" ]; then
  mkdir -p "$HOME/.config/wtf"
  cp "$DOTFILES_DIR/wtf/.config/wtf/config.yml.example" "$HOME/.config/wtf/config.yml"
  echo "  Created ~/.config/wtf/config.yml - Please edit repositories"
else
  echo "  [SKIP] ~/.config/wtf/config.yml already exists"
fi

# ----------------------------------------
# git-lfs（stow後に実行: ~/.gitconfig のリンク先を参照するため）
# ----------------------------------------
ensure_git_lfs

# ----------------------------------------
# Homebrew (macOS)
# ----------------------------------------
if [[ "$OSTYPE" == "darwin"* ]]; then
  echo "Installing Homebrew packages..."
  brew bundle --file="$DOTFILES_DIR/Brewfile" || true
  brew install satococoa/tap/wtp || true
fi

# ----------------------------------------
# iTerm2 (macOS)
# ----------------------------------------
setup_iterm2

# ----------------------------------------
# macOS settings
# ----------------------------------------
if [[ "$OSTYPE" == "darwin"* ]]; then
  echo "Applying macOS settings..."
  "$DOTFILES_DIR/lib/macos.sh"
fi

# ----------------------------------------
# mise (runtime version manager)
# ----------------------------------------
if command -v mise &> /dev/null; then
  echo "Setting up mise..."
  mise trust "$DOTFILES_DIR/mise/.config/mise/config.toml"
  mise use -g node@24

  echo "Installing global npm packages..."
  mise exec -- npm install -g czg cz-git difit @openai/codex @playwright/cli takt

  # Load local env for GITHUB_TOKEN
  [[ -f "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"

  if [ -z "$GITHUB_TOKEN" ]; then
    echo "  GITHUB_TOKEN not set in ~/.zshrc.local - skipping czg setup"
  else
    echo "Configuring czg..."
    mise exec -- czg --api-key="$GITHUB_TOKEN" --api-endpoint="https://models.inference.ai.azure.com" --api-model="gpt-4o-mini"
  fi
fi

# ----------------------------------------
# herdr (エージェント多重化ターミナル)
# ----------------------------------------
# Claude Code 用フックを導入し、herdr にセッション識別情報を渡す。
# ~/.claude/hooks/herdr-agent-state.sh の設置と
# ~/.claude/settings.json の SessionStart への追記を行う（冪等・既存フックは保持）。
if command -v herdr &> /dev/null; then
  echo "Installing herdr Claude Code integration..."
  herdr integration install claude || true

  # Ctrl-click したファイルパスを既定アプリで開くプラグインを登録する（再登録しても同じ結果になる）
  echo "Linking herdr plugins..."
  herdr plugin link "$DOTFILES_DIR/herdr-plugins/open-file-link" > /dev/null || true
else
  echo "  [SKIP] herdr not found - skipping Claude Code integration"
fi

# ----------------------------------------
# Done
# ----------------------------------------
echo ""
echo "Done!"
echo ""
echo "Next steps:"
echo "  1. Edit ~/.zshrc.local with your tokens"
echo "  2. Edit ~/.gitconfig.local with your name/email"
echo "  3. Restart your terminal or run: source ~/.zshrc"
echo "  4. Open nvim to install plugins automatically"
echo "  5. If claude was skipped: move ~/.claude/CLAUDE.md aside and run: stow claude"
