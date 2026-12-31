# Personal defaults. Runtime, client and machine-specific setup stays local.
typeset -U path PATH
# This file is a link into the dotfiles checkout, wherever that is: find dot/bin from it.
dotfiles=${${(%):-%x}:A:h:h}
path=("$dotfiles/dot/bin" "$HOME/.local/bin" $path)
unset dotfiles
export EDITOR=nvim

# Oh My Zsh is optional and installed manually; keep the existing avit theme.
export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_THEME=avit
plugins=(git)
if [[ -o interactive && -r "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=246'
if [[ -o interactive ]]; then
  for brew_prefix in "${HOMEBREW_PREFIX:-/opt/homebrew}" /usr/local; do
    autosuggestions="$brew_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    if [[ -r "$autosuggestions" ]]; then
      source "$autosuggestions"
      break
    fi
  done
  unset brew_prefix autosuggestions
fi

alias gg='lazygit'
alias desktop-hide='defaults write com.apple.finder CreateDesktop false && killall Finder'
alias desktop-show='defaults write com.apple.finder CreateDesktop true && killall Finder'

docker-stop-all() {
  local containers
  containers=$(command docker ps -q) || return
  [[ -n "$containers" ]] || return 0
  command docker stop ${(f)containers}
}

note() {
  if [[ -z "${OBSIDIAN_VAULT:-}" ]]; then
    print -u2 'Set OBSIDIAN_VAULT in ~/.config/zsh/local.zsh first.'
    return 1
  fi
  cd -- "$OBSIDIAN_VAULT"
}

# Preserve the existing prompt preference without configuring a Ruby runtime.
ruby_prompt_info() { return 0; }

if [[ -r "$HOME/.config/zsh/functions.zsh" ]]; then
  source "$HOME/.config/zsh/functions.zsh"
fi

# One explicit, unversioned extension point; never source old client snippets.
if [[ -r "$HOME/.config/zsh/local.zsh" ]]; then
  source "$HOME/.config/zsh/local.zsh"
fi
