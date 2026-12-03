#!/usr/bin/env bash
# Instalace balíčků ze seznamů na NOVÉM CachyOS.
#
#   ./install-packages.sh --dry-run     # jen zkontroluje, nic neinstaluje
#   ./install-packages.sh               # nainstaluje (ptá se předem)
#   ./install-packages.sh -y            # bez dotazování
#   ./install-packages.sh --services -y # navíc zapne služby ze services.txt
#
# Spouštěj jako běžný uživatel (ne root) - sudo si vyžádá samo.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$SCRIPT_DIR/packages"
LOG="$SCRIPT_DIR/install-log-$(date +%Y%m%d-%H%M%S).log"
MISSING="$SCRIPT_DIR/missing-packages.txt"

DRY_RUN=0
ASSUME_YES=0
DO_NATIVE=1
DO_AUR=1
DO_DESKTOP=0
DO_SERVICES=0
DO_SYNC=1

BOLD=$'\e[1m'; RED=$'\e[31m'; GRN=$'\e[32m'; YEL=$'\e[33m'; DIM=$'\e[2m'; RST=$'\e[0m'
if [[ ! -t 1 ]]; then BOLD=""; RED=""; GRN=""; YEL=""; DIM=""; RST=""; fi

usage() {
    cat <<EOF
${BOLD}Instalace programů na nový CachyOS${RST}

Použití: $(basename "$0") [volby]

  -n, --dry-run       jen zjistí, co by se instalovalo (nic nemění)
  -y, --yes           neptej se na potvrzení
      --services      zapnout služby ze services.txt
      --no-sync       nepouštět 'pacman -Sy' před instalací
      --desktop       přidat i desktop/session z packages/desktop.txt
      --native-only   jen balíčky z repozitářů
      --aur-only      jen balíčky z AUR
  -h, --help          tato nápověda

Seznamy: $PKG_DIR/native.txt, $PKG_DIR/aur.txt
Log:     $LOG
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)   DRY_RUN=1 ;;
        -y|--yes)       ASSUME_YES=1 ;;
        --services)     DO_SERVICES=1 ;;
        --no-sync)      DO_SYNC=0 ;;
        --desktop)      DO_DESKTOP=1 ;;
        --native-only)  DO_AUR=0 ;;
        --aur-only)     DO_NATIVE=0; DO_DESKTOP=0 ;;
        -h|--help)      usage; exit 0 ;;
        *) echo "Neznámý parametr: $1" >&2; usage; exit 2 ;;
    esac
    shift
done

# --- logování: vše viditelné i v souboru -------------------------------------
exec > >(tee -a "$LOG") 2>&1

say()  { printf '%s\n' "$*"; }
head2() { printf '\n%s== %s ==%s\n' "$BOLD" "$*" "$RST"; }
ok()   { printf '%s  ✔%s %s\n' "$GRN" "$RST" "$*"; }
warn() { printf '%s  !%s %s\n' "$YEL" "$RST" "$*"; }
err()  { printf '%s  ✘%s %s\n' "$RED" "$RST" "$*"; }

read_list() {  # $1 = soubor
    [[ -f "$1" ]] || return 0
    grep -vE '^[[:space:]]*(#|$)' "$1" | sed -E 's/[[:space:]]*#.*$//' | tr -d ' '
}

confirm() {
    (( ASSUME_YES )) && return 0
    (( DRY_RUN )) && return 0
    local ans
    read -r -p "$1 [a/N] " ans </dev/tty
    [[ "$ans" =~ ^[aAyY]$ ]]
}

# --- kontroly ---------------------------------------------------------------
if [[ $EUID -eq 0 ]]; then
    err "Nespouštěj tento skript jako root. Spusť ho jako svůj uživatel."
    exit 1
fi
command -v pacman >/dev/null || { err "Chybí pacman - tohle není Arch/CachyOS."; exit 1; }
command -v sudo   >/dev/null || { err "Chybí sudo."; exit 1; }

say "${BOLD}CachyOS - obnova programů${RST}"
say "${DIM}log: $LOG${RST}"
(( DRY_RUN )) && say "${YEL}REŽIM DRY-RUN: nic se neinstaluje${RST}"

head2 "Ověření sudo"
if (( ! DRY_RUN )); then
    sudo -v || { err "sudo nefunguje."; exit 1; }
fi

if (( DO_SYNC )) && (( ! DRY_RUN )); then
    head2 "Synchronizace databáze repozitářů"
    sudo pacman -Sy --noconfirm || warn "pacman -Sy selhal, pokračuji se starou databází."
fi

# --- rozdělení balíčků: už nainstalované / dostupné / chybějící --------------
declare -a n_install=() n_have=() n_missing=()
declare -a a_install=() a_have=() a_missing=()

filter_pkg() {  # $1 = seznam, $2.. = jména
    local list="$1"; shift
    local p pkg
    for pkg in "$@"; do
        [[ -z "$pkg" ]] && continue
        if pacman -Qq "$pkg" >/dev/null 2>&1; then
            case "$list" in
                native|desktop) n_have+=("$pkg") ;;
                aur)    a_have+=("$pkg") ;;
            esac
        elif pacman -Si "$pkg" >/dev/null 2>&1; then
            case "$list" in
                native|desktop) n_install+=("$pkg") ;;
                aur)    a_install+=("$pkg") ;;
            esac
        else
            case "$list" in
                native|desktop) n_missing+=("$pkg") ;;
                aur)    a_missing+=("$pkg") ;;
            esac
        fi
    done
}

mapfile -t native_list  < <(read_list "$PKG_DIR/native.txt")
mapfile -t aur_list     < <(read_list "$PKG_DIR/aur.txt")
mapfile -t desktop_list < <(read_list "$PKG_DIR/desktop.txt")

if (( DO_NATIVE )); then
    head2 "Kontrola repozitářových balíčků (${#native_list[@]})"
    filter_pkg native "${native_list[@]}"
    ok "už nainstalováno: ${#n_have[@]}"
    ok "k instalaci:      ${#n_install[@]}"
    (( ${#n_missing[@]} )) && warn "nenalezeno v repozitářích: ${#n_missing[@]}"

    if (( DO_DESKTOP )); then
        head2 "Desktop / session (${#desktop_list[@]})"
        filter_pkg desktop "${desktop_list[@]}"
        # kolik z desktop seznamu ještě chybí
        desktop_added=0
        for p in "${desktop_list[@]}"; do
            pacman -Qq "$p" >/dev/null 2>&1 || desktop_added=$(( desktop_added + 1 ))
        done
        ok "k instalaci:      $desktop_added"
        ok "už nainstalováno: $(( ${#desktop_list[@]} - desktop_added ))"
    fi

    # odstranění duplicit (balíček může být v native.txt i v desktop.txt)
    (( ${#n_install[@]} )) && mapfile -t n_install < <(printf '%s\n' "${n_install[@]}" | awk '!s[$0]++')
    (( ${#n_have[@]} ))    && mapfile -t n_have    < <(printf '%s\n' "${n_have[@]}"    | awk '!s[$0]++')
    (( ${#n_missing[@]} )) && mapfile -t n_missing < <(printf '%s\n' "${n_missing[@]}" | awk '!s[$0]++')
fi

# AUR helper - zjistit nebo doinstalovat
AUR_HELPER=""
if (( DO_AUR )); then
    for h in yay paru; do command -v "$h" >/dev/null && { AUR_HELPER="$h"; break; }; done
    if [[ -z "$AUR_HELPER" ]] && (( ! DRY_RUN )); then
        head2 "AUR helper není - instaluji yay"
        sudo pacman -S --needed --noconfirm yay && AUR_HELPER=yay
    fi
    head2 "Kontrola AUR balíčků (${#aur_list[@]})"
    if [[ -n "$AUR_HELPER" ]]; then
        local_filter() {  # AUR: dostupnost přes helper
            local pkg
            for pkg in "${aur_list[@]}"; do
                [[ -z "$pkg" ]] && continue
                if pacman -Qq "$pkg" >/dev/null 2>&1; then
                    a_have+=("$pkg")
                elif "$AUR_HELPER" -Si "$pkg" >/dev/null 2>&1; then
                    a_install+=("$pkg")
                else
                    a_missing+=("$pkg")
                fi
            done
        }
        local_filter
        ok "už nainstalováno: ${#a_have[@]}"
        ok "k instalaci:      ${#a_install[@]}"
        (( ${#a_missing[@]} )) && warn "nenalezeno v AUR: ${#a_missing[@]}"
    else
        warn "AUR helper chybí - AUR balíčky přeskočeny."
        a_missing=("${aur_list[@]}")
    fi
fi

# --- souhrn chybějících ------------------------------------------------------
declare -a failed=()
if (( ${#n_missing[@]} + ${#a_missing[@]} )); then
    {
        echo "# Balíčky, které na novém systému nebyly nalezené (repo/AUR)"
        printf '%s\n' "${n_missing[@]}" "${a_missing[@]}" | sed '/^$/d'
    } > "$MISSING"
    head2 "Nenalezené balíčky"
    printf '  %s\n' "${n_missing[@]}" "${a_missing[@]}" | sed '/^$/d' | sed 's/^/  /'
    say "${DIM}  zapsáno do $MISSING${RST}"
else
    rm -f "$MISSING"
fi

# --- plán --------------------------------------------------------------------
count_skipped() { grep -cE '^[[:space:]]*#[[:space:]]*[A-Za-z0-9@._]' "$1" 2>/dev/null || true; }
skipped=$(( $(count_skipped "$PKG_DIR/native.txt") + $(count_skipped "$PKG_DIR/aur.txt") ))

head2 "Plán"
say "  z repozitářů : ${#n_install[@]}"
if (( DO_DESKTOP )); then
    say "  z toho desktop: ${desktop_added:-0}"
fi
say "  z AUR        : ${#a_install[@]}"
say "  přeskočeno   : $(( ${#n_have[@]} + ${#a_have[@]} ))"
(( skipped )) && say "  odškrtnuto # : $skipped  ${DIM}(neinstaluje se)${RST}"
(( DO_SERVICES )) && say "  služby       : $(read_list "$SCRIPT_DIR/services.txt" | wc -l)"

if (( DRY_RUN )); then
    (( ${#n_install[@]} )) && { say ""; say "${BOLD}Repozitáře:${RST}"; printf '  %s\n' "${n_install[@]}"; }
    (( ${#a_install[@]} )) && { say ""; say "${BOLD}AUR:${RST}";        printf '  %s\n' "${a_install[@]}"; }
    say ""
    ok "Dry-run dokončen, nic se nezměnilo."
    exit 0
fi

if (( ${#n_install[@]} + ${#a_install[@]} == 0 )); then
    ok "Vše už je nainstalované."
else
    confirm "Pokračovat v instalaci?" || { warn "Přerušeno uživatelem."; exit 130; }
fi

# --- instalace z repozitářů --------------------------------------------------
if (( ${#n_install[@]} )); then
    head2 "Instalace z repozitářů"
    if ! sudo pacman -S --needed --noconfirm "${n_install[@]}"; then
        warn "Hromadná instalace selhala, zkouším po jednom."
        for p in "${n_install[@]}"; do
            sudo pacman -S --needed --noconfirm "$p" || failed+=("$p")
        done
    fi
fi

# --- instalace z AUR ---------------------------------------------------------
if (( ${#a_install[@]} )) && [[ -n "$AUR_HELPER" ]]; then
    head2 "Instalace z AUR ($AUR_HELPER)"
    if ! "$AUR_HELPER" -S --needed --noconfirm "${a_install[@]}"; then
        warn "Hromadná instalace z AUR selhala, zkouším po jednom."
        for p in "${a_install[@]}"; do
            "$AUR_HELPER" -S --needed --noconfirm "$p" || failed+=("$p(AUR)")
        done
    fi
fi

# --- služby ------------------------------------------------------------------
if (( DO_SERVICES )); then
    head2 "Zapínání služeb"
    while read -r unit; do
        [[ -z "$unit" ]] && continue
        if systemctl is-enabled --quiet "$unit" 2>/dev/null; then
            say "  ${DIM}již zapnuto:${RST} $unit"
        else
            sudo systemctl enable --now "$unit" && ok "$unit" || { err "$unit"; failed+=("$unit"); }
        fi
    done < <(read_list "$SCRIPT_DIR/services.txt")
fi

# --- závěr -------------------------------------------------------------------
head2 "Výsledek"
if (( ${#failed[@]} )); then
    err "Nepodařilo se: ${#failed[@]}"
    printf '  %s\n' "${failed[@]}"
    say ""
    say "Zkus je doinstalovat ručně:  yay -S <balíček>"
else
    ok "Hotovo, bez chyb."
fi
say ""
say "${DIM}Log: $LOG${RST}"
(( ${#failed[@]} )) && exit 1
exit 0
