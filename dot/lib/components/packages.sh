# shellcheck shell=bash
# Homebrew packages from Brewfile. Tools and fonts are always installed; apps are chosen.
# Apps left out on this Mac are remembered here, never in the repository.
PACKAGES_SKIPPED_FILE="$HOME/.local/state/dotfiles/skipped-apps"

# A new Mac may not have brew on PATH yet.
packages_need_brew() {
    local brew
    command -v brew >/dev/null 2>&1 && return
    for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [ -x "$brew" ] || continue
        eval "$("$brew" shellenv)"
        return
    done
    fail 'Homebrew assente: installarlo da https://brew.sh e rilanciare dot init'
}

packages_apps() { sed -n 's/^cask "\([^"]*\)".*/\1/p' "$ROOT/Brewfile" | grep -v '^font-'; }

# Set `skipped` to the space-delimited apps to leave out. Only missing apps are asked about.
packages_choose() {
    local app installed missing=''
    skipped=' '
    [ "$all" -eq 0 ] || return 0
    if [ -r "$PACKAGES_SKIPPED_FILE" ]; then
        while read -r app; do skipped="$skipped$app "; done < "$PACKAGES_SKIPPED_FILE"
    fi
    installed=$(brew list --cask -1 2>/dev/null) || installed=
    for app in $(packages_apps); do
        printf '%s\n' "$installed" | grep -qxF "$app" || missing="$missing$app"$'\n'
    done
    missing=${missing%$'\n'}
    [ -n "$missing" ] || { printf 'App: già tutte installate.\n'; return 0; }
    if [ "$dry" -eq 1 ]; then
        printf 'App mancanti, da scegliere: %s\n' "$(printf '%s' "$missing" | tr '\n' ' ')"
        return 0
    fi
    skipped=$(checklist 'Quali app installo?' "$missing") || fail 'scelta annullata, nessuna modifica (--all installa tutte le app)'
    skipped=${skipped%.}
    mkdir -p "$(dirname -- "$PACKAGES_SKIPPED_FILE")"
    for app in $skipped; do printf '%s\n' "$app"; done > "$PACKAGES_SKIPPED_FILE"
}

packages_install() {
    local bundle line app result=0
    [ "$dry" -eq 0 ] || { printf 'Dry-run: brew bundle, nessuna installazione.\n'; return 0; }
    bundle=$(mktemp "${TMPDIR:-/tmp}/dot-brewfile.XXXXXX")
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            'cask "'*)
                app=${line#cask \"}; app=${app%%\"*}
                case "$skipped" in *" $app "*) continue ;; esac ;;
        esac
        printf '%s\n' "$line"
    done < "$ROOT/Brewfile" > "$bundle"
    # Without --verbose, brew bundle hides downloads until everything is installed.
    printf 'Download e installazione: possono servire diversi minuti e la password del Mac.\n'
    brew bundle install --verbose --file="$bundle" --no-upgrade || result=1
    rm -f "$bundle"
    return "$result"
}
