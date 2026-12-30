# shellcheck shell=bash
# Inspect local Git metadata, never contacting the upstream, then apply macOS settings.
cmd_update() {
    local state upstream
    command -v git >/dev/null 2>&1 || fail 'Git assente'
    # Avoid optional index refresh writes during read-only checks.
    export GIT_OPTIONAL_LOCKS=0
    state=$(git -C "$ROOT" status --porcelain --untracked-files=normal) || fail 'impossibile leggere lo stato Git'
    [ -z "$state" ] || fail 'repository sporco: nessun aggiornamento; rivedere e salvare prima le modifiche'
    git -C "$ROOT" rev-parse --verify HEAD >/dev/null 2>&1 || fail 'nessun commit: configurare Git manualmente'
    upstream=$(git -C "$ROOT" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null) || fail 'nessun upstream configurato: nessuna rete o modifica eseguita'
    printf 'Upstream locale noto: %s (può essere obsoleto; nessun fetch)\n' "$upstream"
    git -C "$ROOT" rev-list --left-right --count 'HEAD...@{upstream}'
    printf '%s\n' 'Conteggi: commit solo locali / solo upstream noto.' \
        'Questo comando non aggiorna i file del repository. Prima di un fetch/pull manuale esaminare le modifiche:' \
        'i file già collegati cambiano immediatamente quando cambia il repository.' \
        'Non effettuare merge automatici: usare soltanto avanzamenti fast-forward espliciti dopo revisione.'
    [ "$target_set" -eq 1 ] || macos_defaults_apply
}
