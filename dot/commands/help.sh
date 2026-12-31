# shellcheck shell=bash
# Public command list and safety guarantees.
cmd_help() {
    cat <<'HELP'
Uso: dot [help|diff|apply|link|doctor|init|update] [--dry-run] [--target DIR]
     dot init [--all] [--vault DIR] [--dry-run]
     dot export|import [APP] [--vault DIR] [--dry-run]
     dot init|update --only macos_defaults [--dry-run]
  diff    Simulazione Stow, senza scritture (non un diff dei contenuti).
  apply   Preflight e collegamenti Stow file per file; mai adotta/sovrascrive.
          Copia da dot/seeds le configurazioni iniziali mancanti.
  export  Preferenze delle app di questo Mac -> apps/; nessun commit.
  import  apps/ -> questo Mac: anteprima, conferma e backup.
          APP: amethyst, rectangle, iterm2, docker-desktop, bazecor, obsidian; senza APP, tutte.
          --vault: vault Obsidian; se manca, usa OBSIDIAN_VAULT.
  link    Collega dot in ~/.local/bin, per usarlo senza percorso.
  doctor  Controlli locali, simulazione Stow e differenze delle preferenze macOS.
  init    Prepara questo Mac: pacchetti (con scelta delle app), collegamenti,
          identità Git, Oh My Zsh, Ligalex Mono e preferenze macOS.
          Chiede prima di spostare file esistenti in un backup. --all: tutte le app.
  update  Stato Git locale (NON fetch/pull/apply) e preferenze macOS.
init e update scrivono senza conferma le preferenze di home/.config/macos/defaults.conf.
--only macos_defaults applica solo quelle. --dry-run non scrive nulla.
--target deve esistere; default: HOME. Non vale per init; con update salta le preferenze macOS.
HELP
}
