# shellcheck shell=bash
# A linking simulation, not a content diff.
cmd_diff() {
    need_stow
    stow_run --simulate
}
