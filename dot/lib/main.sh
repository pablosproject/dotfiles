# shellcheck shell=bash
# Parse the original command/option interface, validate the target, then dispatch.
# Only this allowlist is callable: new command modules must be opted in here.
fail() { printf 'Errore: %s\n' "$*" >&2; exit 1; }
dot_main() {
    local cmd seen dry target only target_set all app vault
    cmd=help
    seen=0
    dry=0
    only=
    all=0
    app=
    vault=
    target_set=0
    target=${HOME:?HOME non definita}
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --dry-run) dry=1 ;;
            --all) all=1 ;;
            --target) [ "$#" -ge 2 ] || fail '--target richiede una directory'; target=$2; target_set=1; shift ;;
            --only) [ "$#" -ge 2 ] || fail '--only richiede un componente'; only=$2; shift ;;
            --vault) [ "$#" -ge 2 ] || fail '--vault richiede una cartella'; vault=$2; shift ;;
            -h|--help) cmd_help; exit 0 ;;
            help|diff|apply|link|doctor|init|update)
                [ "$seen" -eq 0 ] || fail 'specificare un solo comando'
                cmd=$1; seen=1 ;;
            export|import)
                [ "$seen" -eq 0 ] || fail 'specificare un solo comando'
                cmd=$1; seen=1
                case "${2:-}" in ''|-*) ;; *) app=$2; shift ;; esac ;;
            *) fail "argomento sconosciuto: $1" ;;
        esac
        shift
    done
    [ "$cmd" != help ] || { cmd_help; exit 0; }
    [ "$all" -eq 0 ] || [ "$cmd" = init ] || fail '--all vale solo per init'
    if [ -n "$only" ]; then
        case "$cmd" in init|update) ;; *) fail '--only vale solo per init e update' ;; esac
        [ "$only" = macos_defaults ] || fail "componente sconosciuto: $only (disponibile: macos_defaults)"
        # Settings belong to the logged-in user: a target cannot redirect them.
        [ "$target_set" -eq 0 ] || fail '--target non si applica a macos_defaults'
        macos_defaults_apply
        return
    fi
    case "$cmd" in
        export|import)
            [ "$target_set" -eq 0 ] || fail "--target non si applica a $cmd"
            "cmd_$cmd"
            return ;;
    esac
    [ -z "$vault" ] || [ "$cmd" = init ] || fail '--vault vale solo per init, export e import'
    [ -d "$target" ] || fail 'la destinazione deve già esistere (nessuna mkdir automatica)'
    target=$(CDPATH='' cd -- "$target" && pwd -P)
    case "$target/" in "$ROOT/"*) fail 'destinazione interna al repository non consentita' ;; esac
    [ "$target" != / ] || fail 'destinazione / non consentita'
    printf 'Repository: %s\nDestinazione: %s\n' "$ROOT" "$target"
    "cmd_$cmd"
}
