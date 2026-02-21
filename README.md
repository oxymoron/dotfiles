# Dotfiles

Personal dotfiles managed with [GNU Stow](https://www.gnu.org/software/stow/).

Two repos: **personal** (this one, GitHub, all machines) and **work** (internal infra, work machines only). No secrets in either.

## Repository structure

```
~/dotfiles/
├── .gitignore
├── install.sh
├── update.sh
├── README.md
│
├── shared/                          # All machines
│   ├── .zshrc                       # Bootstrap: sources ~/.zshrc.d/*.zsh
│   ├── .zshrc.d/
│   │   ├── 00-path.zsh             # PATH setup ($HOME/bin, $HOME/.local/bin)
│   │   ├── 10-omz.zsh             # Oh My Zsh config + source
│   │   ├── 30-mise.zsh            # mise activation (guarded, portable)
│   │   └── 90-local.zsh           # sources ~/.secrets.zsh + ~/.zshrc.local if they exist
│   ├── .tmux.conf
│   └── .config/
│       ├── git/
│       │   ├── config               # Global git config (XDG location)
│       │   └── ignore               # Global gitignore
│       └── mise/
│           └── config.toml
│
├── linux/                           # Linux machines only
│   ├── .zshrc.d/
│   │   └── 50-linux.zsh
│   └── .config/
│       └── htop/
│           └── htoprc
│
└── macos/                           # macOS machines only
    └── .zshrc.d/
        └── 50-macos.zsh            # Homebrew paths, pbcopy, etc.
```

Each top-level directory is a **stow package**. Running `stow shared` symlinks everything inside `shared/` into `$HOME`. Packages are layered — `shared` provides the base, then `linux` or `macos` adds OS-specific files on top. Because `.zshrc.d/` is a regular directory (not a symlink), stow merges entries from multiple packages into it.

## How .zshrc.d/ works

`.zshrc` is a 6-line bootstrap that sources every `~/.zshrc.d/*.zsh` file in glob (alphabetical) order. The numeric prefix on each file controls load order:

| Range | Purpose | Repo |
|-------|---------|------|
| 00-09 | PATH, env prerequisites | personal |
| 10-19 | Oh My Zsh | personal |
| 20-39 | Aliases, functions, tools | personal |
| 50-59 | OS-specific | personal |
| 60-69 | Work-specific | work |
| 90-99 | Local overrides, secrets | personal |

Gaps between ranges are intentional — they leave room for future additions without renumbering.

## Fresh machine setup

```bash
git clone git@github.com:oxymoron/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh
```

`install.sh` detects the OS, installs prerequisites (stow, zsh, oh-my-zsh, mise), backs up any conflicting files, and runs `stow shared` + `stow <os>`.

## Update

```bash
~/dotfiles/update.sh
```

Pulls latest changes and re-stows all packages. Since files are symlinks, most edits are live immediately after `git pull` — the re-stow is only needed when files are added or removed from a package.

If `~/dotfiles-work` exists, `update.sh` pulls and re-stows it too.

## Work environment setup

Work dotfiles live in a separate repo (`~/dotfiles-work`) on internal infrastructure. They layer on top of the personal dotfiles using the same stow + `.zshrc.d/` pattern.

### Work repo structure

```
~/dotfiles-work/
├── .gitignore
├── install.sh
│
├── work-shared/                     # All work machines
│   ├── .zshrc.d/
│   │   └── 60-work.zsh             # Work env vars, proxy, aliases
│   └── .config/
│       └── git/
│           └── config-work          # Included via includeIf in personal git config
│
├── work-linux/
│   └── .zshrc.d/
│       └── 61-work-linux.zsh
│
└── work-macos/
    └── .zshrc.d/
        └── 61-work-macos.zsh
```

### Setup on a work machine

1. Set up personal dotfiles first (see above).
2. Clone the work repo and stow it:

```bash
git clone <internal-repo-url> ~/dotfiles-work
cd ~/dotfiles-work && stow -t ~ work-shared

# Then stow the OS-specific package:
stow -t ~ work-linux   # or work-macos
```

The `-t ~` flag is needed because stow defaults to the parent of its working directory; here we explicitly target `$HOME`.

### How work git config integrates

The personal `~/.config/git/config` contains:

```gitconfig
[includeIf "gitdir:~/work/"]
    path = ~/.config/git/config-work
```

Any repo under `~/work/` automatically picks up the work git config (e.g. work email, signing key) from `config-work`, which is stowed from the work repo.

## Machine-local files (not committed)

These files are created manually per machine and never committed to either repo:

- `~/.secrets.zsh` — API keys, tokens (`chmod 600`)
- `~/.zshrc.local` — Machine-specific overrides

They are sourced by `90-local.zsh` if they exist.

## Files not managed by dotfiles

- `~/.oh-my-zsh/` — installed by the OMZ installer
- `~/.ssh/` — keys, never in dotfiles
- `~/.config/gh/` — contains OAuth tokens
- `~/.bashrc`, `~/.profile` — stock Ubuntu defaults, zsh is primary shell
