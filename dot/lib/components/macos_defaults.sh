# shellcheck shell=bash
# macOS settings declared in home/.config/macos/defaults.conf.
# init/update write the values that differ; doctor only reports them.
MACOS_DEFAULTS_FILE="$ROOT/home/.config/macos/defaults.conf"

# defaults_run VERB DOMAIN ARGS...: honours the currentHost: prefix.
defaults_run() {
    local verb=$1 domain=$2
    shift 2
    case "$domain" in
        currentHost:*) defaults -currentHost "$verb" "${domain#currentHost:}" "$@" ;;
        *) defaults "$verb" "$domain" "$@" ;;
    esac
}

# True when CURRENT, as printed by `defaults read`, equals VALUE of TYPE.
macos_default_matches() {
    local type=$1 value=$2 current=$3
    [ -n "$current" ] || return 1
    case "$type" in
        bool)
            case "$value" in true) value=1 ;; *) value=0 ;; esac
            [ "$current" = "$value" ] ;;
        int|float) awk -v a="$current" -v b="$value" 'BEGIN { exit !(a + 0 == b + 0) }' ;;
        *) [ "$current" = "$value" ] ;;
    esac
}

# Print DOMAIN<TAB>KEY<TAB>TYPE<TAB>VALUE<TAB>CURRENT for each setting that differs.
macos_defaults_drift() {
    local domain key type value current
    while read -r domain key type value || [ -n "$domain" ]; do
        case "$domain" in ''|\#*) continue ;; esac
        case "$type" in
            bool|int|float|string) [ -n "$value" ] || fail "defaults.conf: valore mancante per $domain $key" ;;
            *) fail "defaults.conf: tipo non valido per $domain $key: $type" ;;
        esac
        # shellcheck disable=SC2088 # a literal ~/ in the file, not a path to expand
        case "$type:$value" in 'string:~/'*) value="$HOME/${value#??}" ;; esac
        current=$(defaults_run read "$domain" "$key" 2>/dev/null) || current=
        macos_default_matches "$type" "$value" "$current" ||
            printf '%s\t%s\t%s\t%s\t%s\n' "$domain" "$key" "$type" "$value" "$current"
    done < "$MACOS_DEFAULTS_FILE"
}

macos_defaults_check() {
    local drift
    drift=$(macos_defaults_drift) || return 1
    if [ -z "$drift" ]; then
        printf 'OK: preferenze macOS allineate\n'
    else
        printf 'Avviso: preferenze macOS diverse da defaults.conf:\n'
        printf '%s\n' "$drift" | awk -F '\t' '{ printf "  %s %s: %s -> %s\n", $1, $2, ($5 == "" ? "(non impostata)" : $5), $4 }'
        printf 'Per applicarle: dot update --only macos_defaults\n'
    fi
}

macos_defaults_apply() {
    local drift left domain key type value current process restart='' logout=0
    drift=$(macos_defaults_drift) || return 1
    [ -n "$drift" ] || { printf 'Preferenze macOS già allineate.\n'; return 0; }
    while IFS=$'\t' read -r domain key type value current; do
        printf '  %s %s: %s -> %s\n' "$domain" "$key" "${current:-(non impostata)}" "$value"
        [ "$dry" -eq 0 ] || continue
        defaults_run write "$domain" "$key" "-$type" "$value" || continue
        case "$domain" in
            com.apple.dock) process=Dock ;;
            com.apple.finder) process=Finder ;;
            com.apple.screencapture) process=SystemUIServer ;;
            *) logout=1; continue ;;
        esac
        case " $restart " in *" $process "*) ;; *) restart="$restart $process" ;; esac
    done <<< "$drift"
    [ "$dry" -eq 0 ] || { printf 'Dry-run: nessuna scrittura.\n'; return 0; }
    for process in $restart; do killall "$process" >/dev/null 2>&1 || true; done
    # A write can succeed without effect, for example under a management profile.
    left=$(macos_defaults_drift) || return 1
    if [ -n "$left" ]; then
        printf 'Errore: preferenze non applicate:\n%s\n' "$(printf '%s\n' "$left" | cut -f1,2)" >&2
        return 1
    fi
    printf 'Preferenze macOS applicate.%s\n' "${restart:+ Riavviati:$restart.}"
    [ "$logout" -eq 0 ] || printf 'Uscire e rientrare nella sessione per tastiera, trackpad e preferenze globali.\n'
}
