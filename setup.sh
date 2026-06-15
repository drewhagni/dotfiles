#!/usr/bin/env bash
set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
DRY_RUN=false

if [[ "${1:-}" == "--dry-run" || "${1:-}" == "-n" ]]; then
  DRY_RUN=true
  echo "==> DRY RUN — no changes will be made"
  echo ""
fi

link() {
  local src="$1" dst="$2"

  if $DRY_RUN; then
    if [ -L "$dst" ]; then
      local current
      current="$(readlink "$dst")"
      if [ "$current" = "$src" ]; then
        echo "  [skip]   $dst (already linked)"
      else
        echo "  [relink] $dst -> $src (currently -> $current)"
      fi
    elif [ -e "$dst" ]; then
      echo "  [backup] $dst -> ${dst}.bak"
      echo "  [link]   $dst -> $src"
    else
      echo "  [link]   $dst -> $src (new)"
    fi
    return
  fi

  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    rm "$dst"
  elif [ -e "$dst" ]; then
    echo "  Backing up $dst -> ${dst}.bak"
    mv "$dst" "${dst}.bak"
  fi
  ln -s "$src" "$dst"
  echo "  $dst -> $src"
}

echo "==> Shell configs"
link "$DOTFILES/zshrc"        "$HOME/.zshrc"
link "$DOTFILES/zprofile"     "$HOME/.zprofile"
link "$DOTFILES/bash_profile" "$HOME/.bash_profile"
link "$DOTFILES/profile"      "$HOME/.profile"

echo "==> Git configs"
link "$DOTFILES/gitconfig"    "$HOME/.gitconfig"
link "$DOTFILES/git/ignore"   "$HOME/.config/git/ignore"

if ! git config --global user.name &>/dev/null; then
  if $DRY_RUN; then
    echo "  [prompt] Will ask for git user.name and user.email"
  else
    read -rp "  Git user.name: " git_name
    read -rp "  Git user.email: " git_email
    git config --global user.name "$git_name"
    git config --global user.email "$git_email"
  fi
else
  echo "  Git user already configured: $(git config --global user.name) <$(git config --global user.email)>"
fi

echo "==> SSH config"
link "$DOTFILES/ssh/config"   "$HOME/.ssh/config"

echo "==> Claude Code settings"
link "$DOTFILES/claude/settings.json" "$HOME/.claude/settings.json"

echo "==> VSCode settings"
link "$DOTFILES/vscode/settings.json"    "$HOME/Library/Application Support/Code/User/settings.json"
link "$DOTFILES/vscode/keybindings.json" "$HOME/Library/Application Support/Code/User/keybindings.json"

echo "==> Cursor settings"
link "$DOTFILES/cursor/settings.json"    "$HOME/Library/Application Support/Cursor/User/settings.json"
link "$DOTFILES/cursor/keybindings.json" "$HOME/Library/Application Support/Cursor/User/keybindings.json"
link "$DOTFILES/cursor/mcp.json"         "$HOME/.cursor/mcp.json"

echo "==> Homebrew packages"
if $DRY_RUN; then
  if command -v brew &>/dev/null; then
    echo "  [would run] brew bundle --file=$DOTFILES/Brewfile --no-lock"
  else
    echo "  [skip] Homebrew not found"
  fi
else
  if command -v brew &>/dev/null; then
    brew bundle --file="$DOTFILES/Brewfile" --no-lock
  else
    echo "  Homebrew not found — skipping. Install from https://brew.sh"
  fi
fi

echo ""
if $DRY_RUN; then
  echo "Dry run complete. Run without --dry-run to apply."
else
  echo "Done! You may need to restart your shell."
fi
