# shellcheck shell=bash
# Downloads that Homebrew does not provide: Oh My Zsh and Ligalex Mono.
oh_my_zsh_install() {
    [ ! -e "$HOME/.oh-my-zsh" ] || { printf 'Oh My Zsh già presente.\n'; return 0; }
    [ "$dry" -eq 0 ] || { printf 'Dry-run: Oh My Zsh da installare.\n'; return 0; }
    git clone --quiet --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
}

LIGALEX_URL=https://github.com/ToxicFrog/Ligaturizer/releases/download/v5/LigaturizedFonts.zip
LIGALEX_SHA256=08a55d37edacdb28aa390593b459739ebc737d3050f2c8d776a2488fe2489543

ligalex_install() {
    local folder result=0
    [ ! -e "$HOME/Library/Fonts/LigalexMono.ttf" ] || { printf 'Ligalex Mono già presente.\n'; return 0; }
    [ "$dry" -eq 0 ] || { printf 'Dry-run: Ligalex Mono da installare.\n'; return 0; }
    folder=$(mktemp -d "${TMPDIR:-/tmp}/dot-font.XXXXXX")
    {
        curl -fsSL -o "$folder/fonts.zip" "$LIGALEX_URL" &&
            printf '%s  %s\n' "$LIGALEX_SHA256" "$folder/fonts.zip" | shasum -a 256 -c - >/dev/null &&
            mkdir -p "$HOME/Library/Fonts" &&
            unzip -q -n -j "$folder/fonts.zip" '*LigalexMono*.ttf' -d "$HOME/Library/Fonts"
    } || result=1
    rm -rf "$folder"
    return "$result"
}
