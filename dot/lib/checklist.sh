# shellcheck shell=bash
# checklist TITLE ITEMS: arrow-key selection of newline-separated ITEMS.
# Reads and updates `skipped`, the space-delimited items left unchecked.
checklist() (
    title=$1
    items=()
    while IFS= read -r item; do items[${#items[@]}]=$item; done <<< "$2"
    count=${#items[@]} current=0 top=0 drawn=0
    # Keep long lists inside the window: title, hint, and one spare line.
    rows=$(tput lines 2>/dev/null) || rows=24
    height=$((rows - 4))
    [ "$height" -ge 3 ] || height=3
    [ "$height" -le "$count" ] || height=$count

    # The interface goes to stderr; only the final selection goes to stdout.
    terminal=
    [ ! -t 0 ] || terminal=$(stty -g)
    trap 'printf "\033[?25h" >&2; [ -z "$terminal" ] || stty "$terminal"' EXIT
    trap 'printf "\n" >&2; exit 130' INT TERM
    [ -z "$terminal" ] || stty -echo -icanon
    printf '\n\033[1m%s\033[0m\n\033[2m↑↓ muovi · spazio seleziona · a tutte/nessuna · invio conferma\033[0m\033[?25l\n' "$title" >&2

    while :; do
        [ "$current" -ge "$top" ] || top=$current
        [ "$current" -lt $((top + height)) ] || top=$((current - height + 1))
        [ "$drawn" -eq 0 ] || printf '\033[%dA' "$height" >&2
        drawn=1
        for ((i = top; i < top + height; i++)); do
            pointer=' ' mark=$'\033[32m◉\033[0m' style=
            case "$skipped" in *" ${items[i]} "*) mark=$'\033[2m◯\033[0m' style=$'\033[2m' ;; esac
            [ "$i" -ne "$current" ] || { pointer=$'\033[36m❯\033[0m'; style=$'\033[36m'; }
            printf '\r\033[2K%s %s %s%s\033[0m\n' "$pointer" "$mark" "$style" "${items[i]}" >&2
        done

        IFS= read -r -n 1 key || exit 1
        if [ "$key" = $'\033' ]; then
            IFS= read -r -n 2 -t 1 rest || rest=
            key=$key$rest
        fi
        case "$key" in
            '') break ;;
            $'\033[A'|k) [ "$current" -eq 0 ] || current=$((current - 1)) ;;
            $'\033[B'|j) [ "$current" -eq $((count - 1)) ] || current=$((current + 1)) ;;
            ' ')
                item=${items[current]}
                case "$skipped" in
                    *" $item "*) skipped="${skipped%% "$item" *} ${skipped#* "$item" }" ;;
                    *) skipped="$skipped$item " ;;
                esac ;;
            a)
                any=0
                for item in "${items[@]}"; do
                    case "$skipped" in *" $item "*) any=1; skipped="${skipped%% "$item" *} ${skipped#* "$item" }" ;; esac
                done
                [ "$any" -eq 1 ] || for item in "${items[@]}"; do skipped="$skipped$item "; done ;;
        esac
    done
    printf '%s.' "$skipped"
)
