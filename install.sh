#!/usr/bin/env bash
set -euo pipefail

# Dotfiles install script — sets up a fresh machine.
# Usage: git clone <repo> ~/dotfiles && cd ~/dotfiles && ./install.sh

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

# --- Detect OS ---
OS="$(uname -s)"
case "$OS" in
  Linux)  OS_PACKAGE="linux" ;;
  Darwin) OS_PACKAGE="macos" ;;
  *)      echo "Unsupported OS: $OS" >&2; exit 1 ;;
esac
echo "Detected OS: $OS (package: $OS_PACKAGE)"

# --- Install prerequisites ---
install_prerequisites() {
  if [[ "$OS" == "Linux" ]]; then
    if command -v apt &>/dev/null; then
      echo "Installing prerequisites via apt..."
      sudo apt update && sudo apt install -y stow zsh git curl
    else
      echo "Warning: apt not found. Install stow, zsh, git, curl manually."
    fi
  elif [[ "$OS" == "Darwin" ]]; then
    if ! command -v brew &>/dev/null; then
      echo "Homebrew not found. Install it from https://brew.sh"
      exit 1
    fi
    echo "Installing prerequisites via brew..."
    brew install stow git curl
  fi
}

install_oh_my_zsh() {
  if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    echo "Installing Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    # Remove the .zshrc that OMZ creates — ours will replace it
    rm -f "$HOME/.zshrc"
  else
    echo "Oh My Zsh already installed."
  fi
}

install_mise() {
  if ! command -v mise &>/dev/null; then
    echo "Installing mise..."
    curl https://mise.run | sh
  else
    echo "mise already installed."
  fi
}

# --- Back up conflicting files ---
backup_conflicts() {
  local backup_dir="$HOME/dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
  local needs_backup=false

  for f in "$HOME/.zshrc" "$HOME/.gitconfig" "$HOME/.tmux.conf"; do
    if [[ -f "$f" && ! -L "$f" ]]; then
      needs_backup=true
      break
    fi
  done

  for d in "$HOME/.config/git" "$HOME/.config/mise" "$HOME/.config/htop"; do
    if [[ -d "$d" && ! -L "$d" ]]; then
      needs_backup=true
      break
    fi
  done

  if $needs_backup; then
    echo "Backing up existing files to $backup_dir"
    mkdir -p "$backup_dir"
    for f in "$HOME/.zshrc" "$HOME/.gitconfig" "$HOME/.tmux.conf"; do
      [[ -f "$f" && ! -L "$f" ]] && mv "$f" "$backup_dir/"
    done
    for d in "$HOME/.config/git" "$HOME/.config/mise" "$HOME/.config/htop"; do
      [[ -d "$d" && ! -L "$d" ]] && mv "$d" "$backup_dir/"
    done
  fi
}

# --- Stow packages ---
stow_packages() {
  echo "Stowing shared package..."
  cd "$DOTFILES_DIR" && stow shared

  echo "Stowing $OS_PACKAGE package..."
  cd "$DOTFILES_DIR" && stow "$OS_PACKAGE"
}

# --- Main ---
install_prerequisites
install_oh_my_zsh
install_mise
backup_conflicts
stow_packages

echo ""
echo "Done! Dotfiles installed."
echo ""
echo "Next steps:"
echo "  1. Open a new terminal to load the new shell config"
echo "  2. Run 'mise install' to install tools from ~/.config/mise/config.toml"
echo "  3. For work machines, clone your work dotfiles repo to ~/dotfiles-work"
echo "     and run its install.sh"
