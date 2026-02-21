# Dotfiles

Personal dotfiles managed with [GNU Stow](https://www.gnu.org/software/stow/).

## Structure

- `shared/` — All machines (zsh, git, tmux, mise)
- `linux/` — Linux-only (htop, etc.)
- `macos/` — macOS-only (Homebrew paths, etc.)

### .zshrc.d/ load order

| Range | Purpose |
|-------|---------|
| 00-09 | PATH, env prerequisites |
| 10-19 | Oh My Zsh |
| 20-39 | Aliases, functions, tools |
| 50-59 | OS-specific |
| 60-69 | Work-specific (from dotfiles-work) |
| 90-99 | Local overrides, secrets |

## Fresh machine setup

```bash
git clone git@github.com:oxxxymoron/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh
```

## Update

```bash
~/dotfiles/update.sh
```

## Machine-local files (not committed)

- `~/.secrets.zsh` — API keys, tokens (chmod 600)
- `~/.zshrc.local` — Machine-specific overrides
