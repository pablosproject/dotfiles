# Homebrew's documented shell environment, on Apple Silicon or Intel.
for brew_binary in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  if [[ -x "$brew_binary" ]]; then
    eval "$("$brew_binary" shellenv)"
    break
  fi
done
unset brew_binary

typeset -U path PATH
[[ -d "$HOME/.docker/bin" ]] && path+=("$HOME/.docker/bin")
export PATH
