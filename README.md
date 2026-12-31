# Dotfiles

My personal macOS configuration: Zsh, Git, Neovim, Zed, Ghostty, Karabiner,
and shared instructions and skills for coding agents. Managed with GNU Stow,
with applications and CLI tools listed in a Brewfile.

These are my own preferences. To use them yourself, fork the repository and review
`Brewfile`, `home/`, and the macOS settings first: `dot init` installs applications
and changes system settings.

## Layout

```text
dotfiles/
├── Brewfile     # applications, CLI tools, and fonts
├── dot/         # standalone Bash CLI (entrypoint: dot/bin/dot)
│   ├── bin/dot  # resolves the checkout and runs the CLI
│   ├── lib/     # argument parsing and safe shared Stow operations
│   ├── commands/ # one module per supported command
│   ├── seeds/   # starting settings for Claude Code, Codex, and Pi
│   └── tests/   # isolated CLI integration checks
├── home/        # mirrors the paths in ~
│   ├── .zshrc
│   ├── .gitconfig
│   ├── .config/ # Neovim, Zed, Karabiner, ...
│   ├── .agents/ # shared agent instructions and skills
│   └── Library/ # Ghostty and Lazygit configuration under Application Support
└── apps/        # app preferences, copied with dot export and dot import
```

Stow links individual files from `home/` into `~`. For example:

```text
~/.config/zed/settings.json → <repo>/home/.config/zed/settings.json
```

These are symlinks, not copies: edits take effect in both places. Shared
directories remain ordinary directories rather than links into the repository.
Preferences in `apps/` are copied instead; see [App preferences](#app-preferences).

## macOS setup scope

This repository covers three separate parts of my Mac setup:

| Part | Source | Current behavior |
| --- | --- | --- |
| Applications, CLI tools, and fonts | `Brewfile` | Installed by `dot init`, which asks which applications to include. |
| Home configuration files | `home/` | Linked file by file with Stow through `dot init` or `dot apply`. |
| macOS settings | `home/.config/macos/defaults.conf` | Dock, Finder, keyboard, trackpad, animation, and screenshot settings, written by `dot init` and `dot update`. |

### macOS settings

`defaults.conf` holds one setting per line: `DOMAIN KEY TYPE VALUE`. `init` and
`update` write only the values that differ, **without asking**, and restart Dock,
Finder, or SystemUIServer when needed. Log out and back in for keyboard,
trackpad, and global settings. `doctor` reports differences without changing them.

```sh
dot update --only macos_defaults --dry-run  # preview
dot update --only macos_defaults            # apply
```

Changes made in System Settings are not captured: edit `defaults.conf` to keep
them, or the next `init` or `update` reverts the settings listed there.

## Getting started

Install [Homebrew](https://brew.sh/), which also installs Git, and follow its final
instructions for `PATH`.

```sh
git clone https://github.com/pablosproject/dotfiles.git "$HOME/Personal_Projects/dotfiles"
cd "$HOME/Personal_Projects/dotfiles"

./dot/bin/dot init --dry-run
./dot/bin/dot init
```

`init` asks almost everything first, then:

1. installs the CLI tools and fonts in `Brewfile`, and the missing applications
   you keep selected (arrows, space, Enter). The choice is remembered on this Mac
   only; `--all` skips the question;
2. links `home/`. If files already exist, it lists them and asks before moving
   them to `~/.local/state/dotfiles/backups/`. Declining skips linking;
3. sets the Git identity and GitHub login in `~/.gitconfig.local`;
4. installs Oh My Zsh and Ligalex Mono when missing;
5. applies the [macOS settings](#macos-settings);
6. offers to import the [app preferences](#app-preferences).

It can be run again at any time and reports what failed. Packages already
installed are not upgraded.

To link files without installing anything, use `dot diff` and `dot apply`.
`diff` previews Stow's linking operations, **not file-content differences**;
`apply` stops on conflicts and never adopts or overwrites existing files.

The full path is only needed the first time: the linked `.zshrc` puts `dot` on
`PATH` in new shells. If you have not linked `.zshrc`, run `./dot/bin/dot link` to add
`dot` to `~/.local/bin`. The checkout can live anywhere, but links point to it: to
move it, remove them first with `stow --dir=. --target="$HOME" --no-folding -D home`,
then run `dot apply` from the new location.

## Commands

These work from any directory:

| Command | What it does |
| --- | --- |
| `dot help` | Show commands and options. |
| `dot diff` | Preview the links Stow would create. |
| `dot apply` | Check for conflicts, then create the links. |
| `dot apply --dry-run` | Preview only; make no changes. |
| `dot export [APP]` | Save this Mac's app preferences in `apps/`; it does not commit. |
| `dot import [APP]` | Preview, confirm, back up, then apply `apps/` to this Mac. |
| `dot link` | Link `dot` into `~/.local/bin`; never replaces an existing file. |
| `dot doctor` | Check Git, Homebrew, Stow, linking conflicts, and macOS settings—not every installed app. |
| `dot init` | Set up this Mac; see [Getting started](#getting-started). |
| `dot init --all` | Same, installing every application without asking. |
| `dot update` | Check local Git/upstream state, then apply macOS settings; it does not fetch, pull, link, or upgrade packages. |
| `dot update --only macos_defaults` | Apply macOS settings only, skipping the Git checks. |

`--dry-run` previews `apply`, `init`, `update`, `export`, and `import` without writing.

Use `--target /path/to/empty-directory` with `diff` or `apply` to try the links
outside your home. Create the directory first. The destination is always printed;
do not change it concurrently while applying links.

### CLI maintenance

The CLI uses macOS Bash 3.2, with no packaging framework. `dot/bin/dot` finds the
checkout independently of the working directory; `dot/lib/main.sh` handles options
and dispatches to `dot/commands/`. Shared Stow safety lives in `dot/lib/stow.sh`.
Command modules define functions only; the loader lists them explicitly.
macOS settings live in `dot/lib/components/macos_defaults.sh`.

This layout is inspired by [Dillon Mulroy's dot application](https://github.com/dmmulroy/.dotfiles/tree/f882464d0503176a74f570590ed1443a2c79b235/dot)
(`bin/`, `lib/`, and `commands/`), as is the macOS settings file and how it is
applied. The code is this repository's own, not a copy of his implementation.

Run `dot/tests/run-tests` for syntax, ShellCheck (when available), and integration
checks using temporary checkouts and targets. Tests never deploy to your home
and use a stub instead of the real `defaults`.

### Existing configuration

Even an identical regular file can block Stow. Compare it with the version in
`home/`, keep any changes you need, and move it to a local backup outside the
managed path before retrying `diff` and `apply`. Close the app first if it writes
the file. Stow does not make backups for you.

For example, compare Zed settings with:

```sh
diff -u "$HOME/.config/zed/settings.json" home/.config/zed/settings.json
```

`dot init` can do this for you, moving conflicting files to a backup after asking.

### Agent settings

Claude Code, Codex, and Pi rewrite their own settings, so those files are not
linked. `dot apply` copies the starting versions from `dot/seeds/` when they are
missing and never touches existing ones. Permission modes are not included.

Skills live once in `home/.agents/skills/`; Claude Code, Codex, and Pi link to them.

## Editing and syncing

Edit the canonical files under `home/`, review the diff, and commit only the
changes you want to keep. Apps may also write through these links, so check the
diff before committing.

```sh
git diff
git add home/.config/zed/settings.json
git commit -m "Update Zed settings"
git push
```

On another Mac, start with a clean working tree. Review incoming changes before
updating the checkout: changes to files already linked take effect immediately.

```sh
git status --short
git fetch origin
git diff HEAD..origin/main
git merge --ff-only origin/main
dot diff
dot apply
```

Reapply to link newly added files. Links to files removed from the repository
must be handled manually. Changes to `Brewfile` do not install packages until
you explicitly run Homebrew Bundle.

## Local settings and manual setup

- **Git identity:** kept in `~/.gitconfig.local`, which `dot init` fills in.
- **Machine-specific shell setup:** use `~/.config/zsh/local.zsh` for runtimes,
  paths, and `OBSIDIAN_VAULT` for the `note` function.  Client aliases go in
  `~/.config/zsh/clients/<client>/`, sourced by `local.zsh`.
- **Fonts:** patched MonoLisa is installed separately.
- **Bazecor:** install from the [official releases](https://github.com/Dygmalab/Bazecor/releases).
  Restoring keyboard layouts still needs verification.

## App preferences

Some apps keep preferences in files that cannot be linked. Their selected settings
are stored in `apps/` and copied with two commands:

```sh
dot export            # this Mac → apps/, every app
dot export amethyst   # one app
dot import            # apps/ → this Mac
```

| App | What is copied |
| --- | --- |
| `amethyst` | Layouts, window behavior, shortcuts |
| `rectangle` | Shortcuts, including disabled ones, gaps, and launch at login |
| `iterm2` | Profiles, colors, keys, interface |
| `docker-desktop` | Interface, startup, and notifications |
| `bazecor` | Application settings; **keyboard layouts are not included** |
| `obsidian` | Editor, appearance, hotkeys, and enabled plugins of one vault; no notes. Install the plugins from Obsidian |

- `export` updates only the fields already in `apps/`, so hosts, commands, and paths
  left out stay private. Review `git diff -- apps` before committing. To follow a new
  setting, add its field to the file by hand.
- `import` shows the differences, asks before applying them, and backs up the previous
  preferences in `~/.local/state/dotfiles/backups/`. Other local settings are kept.
  Quit the apps first: open ones are skipped.
- Both accept `--dry-run`. `dot init` runs `import` as its last step.
- Obsidian needs `--vault DIR`, or `OBSIDIAN_VAULT` set in `~/.config/zsh/local.zsh`.
- Open Docker and Bazecor once before importing, so that their settings files exist.

## License

[MIT](LICENSE). Third-party skills keep their own licenses, listed in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
