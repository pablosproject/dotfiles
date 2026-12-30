# shellcheck shell=bash
# Starting settings for apps that rewrite their own file (Claude Code, Codex, Pi).
# dot/seeds mirrors the home. Copied once, only when missing; never linked or updated.
seeds_apply() {
    local file relative
    while IFS= read -r file; do
        relative=${file#"$DOT_APP/seeds/"}
        if [ -e "$target/$relative" ] || [ -L "$target/$relative" ]; then continue; fi
        if [ "$dry" -eq 1 ]; then
            printf 'Configurazione iniziale da copiare: %s\n' "$relative"
        else
            mkdir -p "$(dirname -- "$target/$relative")"
            cp "$file" "$target/$relative"
            printf 'Configurazione iniziale copiata: %s\n' "$relative"
        fi
    done < <(find "$DOT_APP/seeds" -type f ! -name .DS_Store)
}
