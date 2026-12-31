# shellcheck shell=bash
# Set up this Mac: questions first, then the work; app preferences last. Safe to run again.
cmd_init() {
    local skipped git_name git_email conflicts answer link=1 failed=''
    [ "$target_set" -eq 0 ] || fail 'init prepara la home: per una destinazione di prova usare apply --target'
    packages_need_brew
    packages_choose
    conflicts=$(stow_conflicts)
    if [ -n "$conflicts" ]; then
        printf '\n%s file già presenti bloccano i collegamenti:\n' "$(printf '%s\n' "$conflicts" | wc -l | tr -d ' ')"
        printf '%s\n' "$conflicts" | head -10 | sed 's/^/  /'
        [ "$(printf '%s\n' "$conflicts" | wc -l)" -le 10 ] || printf '  ...\n'
        if [ "$dry" -eq 0 ]; then
            printf 'Con s vanno in un backup. Con n non viene collegata NESSUNA configurazione (Zed, Git, shell, skill, ...).\n'
            read -r -p 'Spostarli in un backup e collegare tutto? [s/N] ' answer || answer=
            case "$answer" in s|S|si|SI|sì) ;; *) link=0 ;; esac
        fi
    fi
    git_identity_ask

    printf '\n== Pacchetti\n'
    packages_install || failed="$failed\n  pacchetti Homebrew: vedere i messaggi sopra"
    printf '\n== Configurazioni\n'
    if [ "$dry" -eq 1 ]; then
        printf 'Dry-run: per i dettagli dei collegamenti usare dot diff.\n'
    elif [ "$link" -eq 0 ]; then
        printf 'Collegamenti saltati: nessuna configurazione è attiva.\n'
        failed="$failed\n  collegamenti: rifiutati; rilanciare dot init e rispondere s"
    else
        stow_replace_conflicts || failed="$failed\n  collegamenti: vedere dot diff"
    fi
    git_identity_apply || failed="$failed\n  identità Git: impostarla in ~/.gitconfig.local"
    printf '\n== Shell e font\n'
    oh_my_zsh_install || failed="$failed\n  Oh My Zsh"
    ligalex_install || failed="$failed\n  font Ligalex Mono"
    printf '\n== Preferenze macOS\n'
    (macos_defaults_apply) || failed="$failed\n  preferenze macOS"

    # Last, because the apps must be installed first.
    printf '\n== Preferenze delle app\n'
    app_preferences import || failed="$failed\n  preferenze delle app: ripetere con dot import"

    printf '\nDa fare a mano: accessi e permessi delle app, runtime (Node, Java, ...),\n'
    printf 'Claude Code, Codex, Pi, Herdr, Bazecor, MonoLisa e i plugin Obsidian.\n'
    if [ -n "$failed" ]; then
        printf 'Non riusciti (rilanciare dot init dopo aver risolto):%b\n' "$failed" >&2
        return 1
    fi
    [ "$dry" -eq 1 ] || printf 'Fatto. Aprire una nuova shell.\n'
}
