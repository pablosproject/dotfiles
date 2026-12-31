# shellcheck shell=bash
# Load definitions only. Ordering is explicit; no plugins or arbitrary discovery.
# DOT_APP and ROOT are resolved by bin/dot, never taken from the environment.
# shellcheck source=stow.sh
source "$DOT_APP/lib/stow.sh"
# shellcheck source=checklist.sh
source "$DOT_APP/lib/checklist.sh"
# shellcheck source=components/packages.sh
source "$DOT_APP/lib/components/packages.sh"
# shellcheck source=components/git_identity.sh
source "$DOT_APP/lib/components/git_identity.sh"
# shellcheck source=components/shell_and_font.sh
source "$DOT_APP/lib/components/shell_and_font.sh"
# shellcheck source=components/app_preferences.sh
source "$DOT_APP/lib/components/app_preferences.sh"
# shellcheck source=components/seeds.sh
source "$DOT_APP/lib/components/seeds.sh"
# shellcheck source=components/macos_defaults.sh
source "$DOT_APP/lib/components/macos_defaults.sh"
# shellcheck source=../commands/help.sh
source "$DOT_APP/commands/help.sh"
# shellcheck source=../commands/diff.sh
source "$DOT_APP/commands/diff.sh"
# shellcheck source=../commands/apply.sh
source "$DOT_APP/commands/apply.sh"
# shellcheck source=../commands/doctor.sh
source "$DOT_APP/commands/doctor.sh"
# shellcheck source=../commands/init.sh
source "$DOT_APP/commands/init.sh"
# shellcheck source=../commands/update.sh
source "$DOT_APP/commands/update.sh"
# shellcheck source=../commands/link.sh
source "$DOT_APP/commands/link.sh"
# shellcheck source=../commands/export.sh
source "$DOT_APP/commands/export.sh"
# shellcheck source=../commands/import.sh
source "$DOT_APP/commands/import.sh"
# shellcheck source=main.sh
source "$DOT_APP/lib/main.sh"
