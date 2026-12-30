# shellcheck shell=bash
# Never link until the complete package passes simulation.
cmd_apply() {
    need_stow
    stow_run --simulate || fail 'conflitti: nessun collegamento applicato; risolverli manualmente'
    if [ "$dry" -eq 0 ]; then
        stow_run || fail 'collegamento non riuscito'
        printf 'Collegamenti applicati. Nessun export app importato.\n'
    fi
    seeds_apply
}
