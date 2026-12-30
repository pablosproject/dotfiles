# shellcheck shell=bash
# Name, email, and GitHub login in ~/.gitconfig.local, outside the repository.
GIT_LOCAL_CONFIG="$HOME/.gitconfig.local"

# Set `git_name` and `git_email` when this Mac has no identity yet.
git_identity_ask() {
    git_name= git_email=
    ! git config --file "$GIT_LOCAL_CONFIG" user.email >/dev/null 2>&1 || return 0
    [ "$dry" -eq 0 ] || { printf 'Identità Git da impostare.\n'; return 0; }
    printf '\nIdentità Git (Invio per saltare)\n'
    read -r -p 'Nome: ' git_name || return 0
    read -r -p 'Email: ' git_email || return 0
}

git_identity_apply() {
    [ "$dry" -eq 0 ] || return 0
    if [ -n "$git_name" ] && [ -n "$git_email" ]; then
        git config --file "$GIT_LOCAL_CONFIG" user.name "$git_name"
        git config --file "$GIT_LOCAL_CONFIG" user.email "$git_email"
    fi
    # Linking replaces the ~/.gitconfig where `gh auth setup-git` stored this.
    if ! git config --file "$GIT_LOCAL_CONFIG" --get-regexp '^credential\.' >/dev/null 2>&1; then
        git config --file "$GIT_LOCAL_CONFIG" 'credential.https://github.com.helper' '!gh auth git-credential'
    fi
    git config --file "$GIT_LOCAL_CONFIG" user.email >/dev/null 2>&1
}
