# Bootstrap: source all modules in ~/.zshrc.d/ in glob order
if [[ -d "$HOME/.zshrc.d" ]]; then
  for f in "$HOME"/.zshrc.d/*.zsh(N); do
    source "$f"
  done
  unset f
fi
