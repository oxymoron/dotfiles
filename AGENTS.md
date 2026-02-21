# Dotfiles Migration Guide for AI Agents

You are helping the user migrate an existing machine to this GNU Stow-managed dotfiles system. The machine already has dotfiles (possibly default, possibly customized). Your job is to **analyze what's there, preserve anything valuable, and safely switch over**.

## Before you start

Read `README.md` in this repo to understand the structure.

Key facts:
- This repo uses GNU Stow. Each top-level directory (`shared/`, `linux/`, `macos/`) is a stow package that gets symlinked into `$HOME`.
- `.zshrc` is a bootstrap that sources `~/.zshrc.d/*.zsh` in alphabetical order. The numeric prefix controls load order (00-09 = PATH, 10-19 = OMZ, 20-39 = tools, 50-59 = OS, 60-69 = work, 90-99 = local overrides).
- Machine-local secrets go in `~/.secrets.zsh`, machine-local overrides go in `~/.zshrc.local`. Neither is committed.

## Phase 1: Analyze existing dotfiles

Read and analyze **every** file listed below. For each one, determine: does it exist? Is it a regular file or symlink? Does it contain customizations beyond the default?

### Files to inspect

```
~/.zshrc
~/.bashrc
~/.bash_profile
~/.profile
~/.gitconfig
~/.config/git/config
~/.config/git/ignore
~/.tmux.conf
~/.config/mise/config.toml
~/.config/htop/htoprc
~/.zshrc.d/            (check if directory already exists)
~/.secrets.zsh         (check if exists — never read contents, just note existence)
~/.zshrc.local         (check if exists)
~/.oh-my-zsh/          (check if directory exists)
```

### What to look for in ~/.zshrc

The default OMZ `.zshrc` is mostly comments. Extract and categorize every **uncommented, active line**:

1. **OMZ boilerplate** — `export ZSH=`, `ZSH_THEME=`, `plugins=(...)`, `source $ZSH/oh-my-zsh.sh`. These are handled by `10-omz.zsh` in the repo. Note the theme name and plugins list — if they differ from `robbyrussell` / `(git)`, you'll need to update `10-omz.zsh` or put overrides in `~/.zshrc.local`.
2. **PATH modifications** — handled by `00-path.zsh`. Check if there are extra PATH entries beyond `$HOME/bin` and `$HOME/.local/bin`.
3. **mise/asdf/nvm activation** — handled by `30-mise.zsh`. Note if they use a different version manager.
4. **Custom aliases, functions, exports** — these need to go somewhere. Options:
   - If generic (useful on all machines): propose adding a new file in `shared/.zshrc.d/` in the 20-39 range (e.g., `20-aliases.zsh`).
   - If OS-specific: add to `50-linux.zsh` or `50-macos.zsh`.
   - If machine-specific: put in `~/.zshrc.local`.
5. **Secrets** (API keys, tokens, passwords) — must go in `~/.secrets.zsh`, never committed.
6. **Anything else** — evaluate case by case.

### What to look for in ~/.gitconfig or ~/.config/git/config

Compare with `shared/.config/git/config` from this repo. Check for:
- Different `user.name` or `user.email` — if this is a work machine, the work identity should go in `config-work` (from the work dotfiles repo), not override the personal config.
- Custom aliases, diff tools, merge tools, editor settings — propose adding these to the repo's git config if they're useful everywhere, or to `config-work` / `~/.config/git/config` locally if machine-specific.
- Credential helpers — the repo uses `!/usr/bin/env gh auth git-credential`. If the machine uses a different helper (e.g., macOS Keychain, libsecret), note it. The `!/usr/bin/env gh` approach is portable but requires `gh` to be installed and authenticated.

### What to look for in ~/.tmux.conf

Compare with `shared/.tmux.conf` (currently just `set -g mouse on`). If the machine has a more complex tmux config, ask the user whether to merge it into the repo or keep it local.

### Present findings to user

After analysis, present a summary:

```
## Existing dotfiles analysis

### Will be replaced (handled by dotfiles repo)
- ~/.zshrc — default OMZ template, no custom content beyond [list specifics]
- ...

### Custom content to preserve
- ~/.zshrc line 42: `export EDITOR=nvim` → recommend adding to shared/.zshrc.d/20-aliases.zsh
- ~/.gitconfig: custom merge tool → recommend adding to repo's git config
- ...

### Machine-local content (will go in ~/.zshrc.local or ~/.secrets.zsh)
- ...

### No action needed
- ~/.bashrc — stock Ubuntu default, not affected
- ...
```

**Wait for user approval before proceeding to Phase 2.**

## Phase 2: Backup

Create a timestamped backup of everything that will be touched:

```bash
BACKUP_DIR="$HOME/dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
```

Back up each file/directory that exists:

```bash
# Only copy files that actually exist
for f in ~/.zshrc ~/.gitconfig ~/.tmux.conf; do
  [[ -f "$f" ]] && cp "$f" "$BACKUP_DIR/"
done
for d in ~/.config/git ~/.config/mise ~/.config/htop ~/.zshrc.d; do
  [[ -d "$d" ]] && cp -r "$d" "$BACKUP_DIR/"
done
```

Tell the user where the backup is. Make sure the backup completed before continuing.

## Phase 3: Install prerequisites

Detect the OS and install what's missing.

### Required

- **stow** — `apt install stow` (Linux) or `brew install stow` (macOS)
- **zsh** — check `which zsh`; install if missing, set as default shell with `chsh -s $(which zsh)`
- **git** — should already be installed if you're reading this repo
- **curl** — needed for OMZ and mise installers

### Conditional

- **Oh My Zsh** — check for `~/.oh-my-zsh/`. If missing, install with `--unattended` flag. **Important**: the OMZ installer creates its own `~/.zshrc` — delete it after install since ours will replace it.
- **mise** — check `command -v mise`. If missing, install via `curl https://mise.run | sh`. If the machine uses a different version manager (nvm, asdf, pyenv), ask the user whether to switch to mise or keep both.
- **gh** (GitHub CLI) — needed for git credential helper. Check `command -v gh`. If missing, it can be installed later via `mise install` after stow is set up.

### Note on sudo

If you cannot run `sudo` (e.g., in a sandboxed environment), ask the user to install prerequisites manually and confirm when done.

## Phase 4: Clone and prepare the repo

If `~/dotfiles` doesn't already exist:

```bash
git clone git@github.com:oxymoron/dotfiles.git ~/dotfiles
```

If it does exist, pull latest:

```bash
cd ~/dotfiles && git pull --ff-only
```

## Phase 5: Apply custom content

Before running stow, apply any customizations identified in Phase 1.

### Changes to the repo (if user approved adding to repo)

Edit files in `~/dotfiles/` — for example, adding aliases to a new `shared/.zshrc.d/20-aliases.zsh`, or adding git config options to `shared/.config/git/config`. Commit these changes.

### Machine-local files

Create `~/.zshrc.local` and/or `~/.secrets.zsh` with any machine-specific content identified in Phase 1.

If you create `~/.secrets.zsh`, set permissions:

```bash
chmod 600 ~/.secrets.zsh
```

## Phase 6: Remove conflicting files and run stow

**CRITICAL**: Do not open new terminals between removing files and completing stow. If the shell config is broken, the user's current terminal still works but new ones won't.

Emergency restore command (give this to the user before proceeding):

```bash
cp ~/dotfiles-backup-*/.zshrc ~/.zshrc
```

### Remove conflicts

Only remove files that stow will replace. Check each one:

```bash
# Regular files that stow replaces with symlinks
[[ -f ~/.zshrc && ! -L ~/.zshrc ]] && rm ~/.zshrc
[[ -f ~/.gitconfig && ! -L ~/.gitconfig ]] && rm ~/.gitconfig
[[ -f ~/.tmux.conf && ! -L ~/.tmux.conf ]] && rm ~/.tmux.conf

# Directories that stow replaces (only if they're real dirs, not already symlinks)
[[ -d ~/.config/git && ! -L ~/.config/git ]] && rm -r ~/.config/git
[[ -d ~/.config/mise && ! -L ~/.config/mise ]] && rm -r ~/.config/mise
[[ -d ~/.config/htop && ! -L ~/.config/htop ]] && rm -r ~/.config/htop
```

**Do not remove** `~/.zshrc.d/` if it already exists and contains files not from this repo — stow will merge into it.

### Detect OS package

```bash
case "$(uname -s)" in
  Linux)  OS_PACKAGE="linux" ;;
  Darwin) OS_PACKAGE="macos" ;;
esac
```

### Run stow

```bash
cd ~/dotfiles
stow shared
stow "$OS_PACKAGE"
```

If stow reports conflicts, it means a file exists that wasn't removed. Read the error, remove the conflicting file (it should be backed up already), and retry.

## Phase 7: Verify

Run each check and report results:

```bash
# 1. All expected symlinks exist
ls -la ~/.zshrc ~/.tmux.conf ~/.config/git/config ~/.config/mise/config.toml
ls -la ~/.zshrc.d/

# 2. Git config reads correctly
git config user.name
git config user.email
git config credential.https://github.com.helper

# 3. Shell sources without errors
zsh -c 'source ~/.zshrc && echo "OK"'

# 4. Stow dry-run reports no pending changes
cd ~/dotfiles && stow -n shared 2>&1
```

If `mise` is installed, also check:

```bash
mise ls
which node  # or other tools from config.toml
```

Ask the user to open a new terminal and confirm it works.

## Phase 8: Work dotfiles (if applicable)

If this is a work machine, remind the user:

1. Clone the work dotfiles repo to `~/dotfiles-work`
2. Run `stow -d ~/dotfiles-work -t ~ work-shared`
3. Run `stow -d ~/dotfiles-work -t ~ work-linux` or `work-macos`

If the work repo doesn't exist yet and the user wants to create it, follow the structure documented in `README.md` under "Work environment setup".

## Rollback procedure

If anything goes wrong at any point:

```bash
# 1. Unstow everything
cd ~/dotfiles && stow -D shared && stow -D linux  # or macos

# 2. Restore from backup
cp ~/dotfiles-backup-*/.zshrc ~/.zshrc
cp ~/dotfiles-backup-*/.gitconfig ~/.gitconfig
cp ~/dotfiles-backup-*/.tmux.conf ~/.tmux.conf
cp -r ~/dotfiles-backup-*/config-git ~/.config/git
cp -r ~/dotfiles-backup-*/config-mise ~/.config/mise
cp -r ~/dotfiles-backup-*/config-htop ~/.config/htop

# 3. Open new terminal to verify restoration
```

## Common edge cases

- **Machine uses bash, not zsh**: zsh must be installed and set as default shell. The repo doesn't manage `.bashrc` or `.profile` — leave those alone.
- **Machine already has `~/.config/git/config`**: back it up and remove it; stow will symlink the whole `~/.config/git/` directory. Any machine-specific git config goes in `~/.config/git/config-local` (which the user would need to add an `[include]` for).
- **Machine uses nvm/asdf instead of mise**: ask the user. They can keep both (mise won't conflict), switch entirely, or skip `30-mise.zsh` by removing it from the stow package on that machine.
- **Existing `~/.zshrc.d/` directory**: stow will merge into it. Existing files with non-conflicting names will coexist. If a file has the same name as one in the repo, stow will refuse — rename the existing file first.
- **macOS credential helper**: macOS may use `osxkeychain` for git credentials. If the user doesn't use `gh` on that machine, they should override the credential helper in `~/.config/git/config-local` or `~/.zshrc.local`.
- **No sudo access**: ask the user to install prerequisites (stow, zsh, curl) manually and confirm when done. Everything else can run without sudo.
