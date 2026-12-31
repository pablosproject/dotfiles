# shellcheck shell=bash
# App preferences that cannot be linked: snapshots in apps/, copied both ways.
# Python comes with the Apple command line tools, which Homebrew installs.
app_preferences() {
    local action=$1
    shift
    /usr/bin/python3 "$DOT_APP/lib/app_preferences.py" "$action" "$ROOT/apps" "$dry" "${vault:-${OBSIDIAN_VAULT:-}}" "$@"
}
