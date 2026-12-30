# shellcheck shell=bash
# Put `dot` in ~/.local/bin, for shells that do not have dot/bin on PATH.
cmd_link() {
    local link="$target/.local/bin/dot"
    if [ -e "$link" ] && [ ! -L "$link" ]; then
        fail "$link esiste e non è un collegamento: non viene sostituito"
    fi
    if [ -L "$link" ]; then
        case "$(readlink "$link")" in
            "$DOT_APP/bin/dot") printf 'Già collegato: %s\n' "$link"; return 0 ;;
            *) fail "$link punta altrove: $(readlink "$link")" ;;
        esac
    fi
    [ "$dry" -eq 0 ] || { printf 'Dry-run: %s -> %s\n' "$link" "$DOT_APP/bin/dot"; return 0; }
    mkdir -p "$target/.local/bin"
    ln -s "$DOT_APP/bin/dot" "$link"
    printf 'Collegato: %s\nRichiede ~/.local/bin nel PATH.\n' "$link"
}
