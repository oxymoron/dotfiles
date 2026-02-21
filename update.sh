#!/usr/bin/env bash
set -euo pipefail

# Pull latest dotfiles and re-stow packages.
# Usage: ~/dotfiles/update.sh

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

OS="$(uname -s)"
case "$OS" in
  Linux)  OS_PACKAGE="linux" ;;
  Darwin) OS_PACKAGE="macos" ;;
  *)      echo "Unsupported OS: $OS" >&2; exit 1 ;;
esac

echo "Updating personal dotfiles..."
cd "$DOTFILES_DIR"
git pull --ff-only
stow -R shared
stow -R "$OS_PACKAGE"

# Update work dotfiles if present
if [[ -d "$HOME/dotfiles-work" ]]; then
  echo "Updating work dotfiles..."
  cd "$HOME/dotfiles-work"
  git pull --ff-only

  stow -d "$HOME/dotfiles-work" -t "$HOME" -R work-shared

  case "$OS_PACKAGE" in
    linux) stow -d "$HOME/dotfiles-work" -t "$HOME" -R work-linux ;;
    macos) stow -d "$HOME/dotfiles-work" -t "$HOME" -R work-macos ;;
  esac
fi

echo "Done."
