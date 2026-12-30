# shellcheck shell=bash
# Safe Stow operations shared by diff, apply, and diagnostics.
stow_run() (
    # Stow reads .stowrc in HOME and cwd. Do not inherit host options such as --adopt.
    [ ! -e "$ROOT/.stowrc" ] && [ ! -L "$ROOT/.stowrc" ] || fail '.stowrc nel repository non consentito'
    cd "$ROOT" || exit 1
    HOME="$ROOT" stow --dir="$ROOT" --target="$target" --no-folding --verbose=1 "$@" --stow home
)
need_stow() { command -v stow >/dev/null 2>&1 || fail 'GNU Stow assente: installarlo esplicitamente; nessuna installazione automatica'; }

# Existing home paths that block linking, relative to the target. Paths below a
# symlinked directory are left out: moving them would change files elsewhere.
stow_conflicts() {
    local source relative parent
    find "$ROOT/home" \( -type f -o -type l \) | while IFS= read -r source; do
        relative=${source#"$ROOT/home/"}
        [ -e "$target/$relative" ] || [ -L "$target/$relative" ] || continue
        [ ! "$target/$relative" -ef "$source" ] || continue
        parent=$relative
        while [ "$parent" != "${parent%/*}" ]; do
            parent=${parent%/*}
            [ ! -L "$target/$parent" ] || continue 2
        done
        printf '%s\n' "$relative"
    done
}

# Move conflicts to a backup, then link; put them back if linking is refused.
stow_replace_conflicts() {
    local conflicts relative backup
    conflicts=$(stow_conflicts)
    backup="$HOME/.local/state/dotfiles/backups/home-$(date +%Y%m%d-%H%M%S)"
    if [ -n "$conflicts" ]; then
        while IFS= read -r relative; do
            mkdir -p "$(dirname -- "$backup/$relative")"
            mv "$target/$relative" "$backup/$relative" || return 1
        done <<< "$conflicts"
        printf 'Backup dei file precedenti: %s\n' "$backup"
    fi
    (cmd_apply) && return 0
    [ -n "$conflicts" ] || return 1
    while IFS= read -r relative; do
        [ -e "$target/$relative" ] || [ -L "$target/$relative" ] || mv "$backup/$relative" "$target/$relative"
    done <<< "$conflicts"
    printf 'File precedenti ripristinati.\n'
    return 1
}
