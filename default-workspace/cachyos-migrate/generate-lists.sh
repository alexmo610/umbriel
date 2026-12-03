#!/usr/bin/env bash
# Vygeneruje seznamy balíčků ze STÁVAJÍCÍHO (starého) systému.
# Spusť na starém počítači, ideálně než začneš instalovat nový.
#
#   ./generate-lists.sh            # obnoví seznamy, zachová tvoje odškrtnutí (#)
#   ./generate-lists.sh --force    # zahodí i ruční odškrtnutí (čistý seznam)
#
# Balíčky, které nechceš, odškrtni mřížkou:
#   #htop
#   # htop
#   #htop        # nepotřebuju
# Volné poznámky piš dvěma mřížkami (## text) - nespletou se s balíčky.
#
# Výsledek: packages/native.txt, packages/aur.txt, packages/full-snapshot.txt
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$SCRIPT_DIR/packages"
EXCLUDE_FILE="$PKG_DIR/exclude.txt"
MARKER="## poznámky (zachováno z předchozího souboru)"
FORCE=0

usage() {
    cat <<EOF
Vygeneruje seznamy balíčků ze STÁVAJÍCÍHO (starého) systému.

  ./generate-lists.sh           obnoví seznamy, zachová tvoje odškrtnutí (#)
  ./generate-lists.sh --force   zahodí i ruční odškrtnutí (čistý seznam)
  ./generate-lists.sh --help    tato nápověda

Balíčky, které nechceš, odškrtni mřížkou:
  #htop
  # htop
  #htop        # nepotřebuju

Volné poznámky piš dvěma mřížkami (## text) - nespletou se s balíčky.

Výsledek: packages/native.txt, packages/aur.txt, packages/full-snapshot.txt
EOF
}

for arg in "$@"; do
    case "$arg" in
        -f|--force) FORCE=1 ;;
        -h|--help)  usage; exit 0 ;;
        *) echo "Neznámý parametr: $arg" >&2; usage >&2; exit 2 ;;
    esac
done

command -v pacman >/dev/null || { echo "Tohle není Arch/CachyOS (chybí pacman)." >&2; exit 1; }
mkdir -p "$PKG_DIR"

tmp="$(mktemp)"; sorted="$(mktemp)"; out="$(mktemp)"
trap 'rm -f "$tmp" "$sorted" "$out"' EXIT

# --- seznam vyloučených (packages/exclude.txt) -------------------------------
if [[ -f "$EXCLUDE_FILE" ]]; then
    grep -vE '^[[:space:]]*(#|$)' "$EXCLUDE_FILE" | tr -d ' ' | sort -u > "$tmp"
else
    : > "$tmp"
fi

# Všechny nainstalované balíčky - pro rozpoznání "#balicek" vs. volný komentář
declare -A is_pkg=()
while IFS= read -r p; do is_pkg["$p"]=1; done < <(pacman -Qq)

# Zpracuje existující seznam: najde odškrtnuté balíčky a volné poznámky.
# Výsledek do globálních polí disabled[] a free_comments[]
declare -A disabled=()      # balíček -> text za ním (bez #)
declare -a free_comments=() # volné poznámky (text bez úvodních #)

collect_comments() {  # $1 = soubor
    local file="$1" line body name note
    [[ -f "$file" ]] || return 0
    while IFS= read -r line; do
        [[ "$line" =~ ^[[:space:]]*# ]] || continue
        [[ "$line" == "$MARKER" ]] && continue
        body="${line#"${line%%[![:space:]#]*}"}"      # bez úvodních mezer a #
        name="${body%%[[:space:]]*}"
        if [[ -n "$name" && -n "${is_pkg[$name]:-}" ]]; then
            note="${body#"$name"}"
            note="${note#"${note%%[![:space:]]*}"}"
            note="${note#\#}"
            note="${note#"${note%%[![:space:]]*}"}"
            disabled["$name"]="$note"
        else
            free_comments+=("${body}")
        fi
    done < "$file"
}

# Zapíše seznam: odškrtnuté balíčky zůstanou odškrtnuté (a v původním pořadí).
write_list() {  # $1 = výstupní soubor, $2 = soubor s novým seznamem
    local target="$1" fresh="$2" pkg note
    {
        if (( ${#free_comments[@]} )); then
            printf '%s\n' "$MARKER"
            for note in "${free_comments[@]}"; do
                [[ -n "$note" ]] && printf '## %s\n' "$note"
            done
            printf '\n'
        fi
        while IFS= read -r pkg; do
            [[ -z "$pkg" ]] && continue
            if [[ -n "${disabled[$pkg]+x}" ]]; then
                note="${disabled[$pkg]}"
                if [[ -n "$note" ]]; then
                    printf '#%s  # %s\n' "$pkg" "$note"
                else
                    printf '#%s\n' "$pkg"
                fi
            else
                printf '%s\n' "$pkg"
            fi
        done < "$fresh"
    } > "$target"
}

# --- repozitářové balíčky ----------------------------------------------------
pacman -Qqen | grep -vxF -f "$tmp" | sort > "$sorted" || true
if (( ! FORCE )); then
    disabled=(); free_comments=()
    collect_comments "$PKG_DIR/native.txt"
    write_list "$PKG_DIR/native.txt" "$sorted"
else
    cp "$sorted" "$PKG_DIR/native.txt"
fi

# --- AUR balíčky -------------------------------------------------------------
pacman -Qqem | sort > "$sorted"
if (( ! FORCE )); then
    disabled=(); free_comments=()
    collect_comments "$PKG_DIR/aur.txt"
    write_list "$PKG_DIR/aur.txt" "$sorted"
else
    cp "$sorted" "$PKG_DIR/aur.txt"
fi

# --- úplný snímek pro ruční dohledání ---------------------------------------
{
    echo "# Úplný seznam explicitně nainstalovaných balíčků (repo: $(date +%F))"
    echo "# formát: název<TAB>verze<TAB>repo"
    pacman -Qen | awk '{printf "%s\t%s\trepo\n", $1, $2}'
    pacman -Qem | awk '{printf "%s\t%s\tAUR\n",  $1, $2}'
} > "$PKG_DIR/full-snapshot.txt"

count_active()  { grep -vcE '^[[:space:]]*(#|$)' "$1" 2>/dev/null || echo 0; }
count_skipped() { grep -cE  '^[[:space:]]*#[[:space:]]*[A-Za-z0-9@._]' "$1" 2>/dev/null || true; }

printf 'Hotovo.\n'
printf '  repo balíčků   : %s (odškrtnuto: %s)\n' "$(count_active "$PKG_DIR/native.txt")" "$(count_skipped "$PKG_DIR/native.txt")"
printf '  AUR balíčků    : %s (odškrtnuto: %s)\n' "$(count_active "$PKG_DIR/aur.txt")" "$(count_skipped "$PKG_DIR/aur.txt")"
printf '  v exclude.txt  : %s\n' "$(wc -l < "$tmp")"
printf '\nZkontroluj packages/native.txt a packages/aur.txt, pak složku přenes na nový systém.\n'
