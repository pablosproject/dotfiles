# shellcheck shell=bash
# This Mac's app preferences -> apps/. Never commits.
cmd_export() { app_preferences export ${app:+"$app"}; }
