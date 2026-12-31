# shellcheck shell=bash
# apps/ -> this Mac's app preferences, after preview, confirmation, and backup.
cmd_import() { app_preferences import ${app:+"$app"}; }
