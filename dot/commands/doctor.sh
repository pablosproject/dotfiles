# shellcheck shell=bash
# Read-only prerequisite and linking checks.
cmd_doctor() {
    local status=0 tool
    for tool in stow brew git; do
        if command -v "$tool" >/dev/null 2>&1; then
            printf 'OK: %s disponibile\n' "$tool"
        else
            printf 'Manca: %s\n' "$tool"
            status=1
        fi
    done
    printf 'Export apps/: mai applicati da Stow; setup manuale, account, font e runtime: README.md\n'
    if command -v stow >/dev/null 2>&1; then
        stow_run --simulate || status=1
    fi
    [ "$target_set" -eq 1 ] || macos_defaults_check || status=1
    return "$status"
}
