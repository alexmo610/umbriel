#!/usr/bin/env bash
set -euo pipefail

# =====================================================================
# CachyOS x86_64 + Umbriel 0.1.0 (Wayland) — kompletní instalační script
# Vygenerováno z aktuálního systému: všechny explicitně nainstalované
# programy (nativní repozitáře + AUR) + Wayland základ + Umbriel.
# Aktualizováno: 5. 12. 2026 — seznam balíčků + opravy pro práci se
# zavřeným víkem na externím monitoru:
#   * logind: zavřené víko nikdy neuspí (HandleLidSwitch=ignore)
#   * Umbriel: [events] vypne interní panel (eDP-1), když je víko zavřené
#   * Umbriel: autostart jen Noctalia, cheatsheet se na startu neotevírá
# Pozn.: názvy výstupů (eDP-1, DP-3) jsou stroj-specifické — ověř
# `umbriel outputs` a případně uprav [events] a [output.*].
#
# Použití na ČERSTVÉM CachyOS x86_64:  bash install-cachyos-umbriel.sh
# Spouštěj jako BĚŽNÝ uživatel, ne jako root — sudo si script vyžádá sám.
# AUR helper (paru/yay) odmítá běžet jako root, proto by AUR část nefungovala.
# =====================================================================

if [[ ${EUID:-$(id -u)} -eq 0 ]]; then
  echo "CHYBA: nespouštěj tento script jako root." >&2
  echo "AUR helper (paru/yay) odmítá běžet jako root, takže by se AUR balíčky nenainstalovaly." >&2
  echo "Spusť ho jako běžný uživatel:  bash install-cachyos-umbriel.sh" >&2
  echo "(sudo si script vyžádá sám, jen pro pacman.)" >&2
  exit 1
fi

SUDO=(sudo)

# --- kontrola systému --------------------------------------------------
if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "CHYBA: vyžadována architektura x86_64 (CachyOS x86_64)." >&2
  exit 1
fi
if ! grep -qi "cachyos" /etc/os-release 2>/dev/null; then
  echo "VAROVÁNÍ: není detekován CachyOS; pokračuji, ale balíčky míří na CachyOS/Arch." >&2
fi

# --- aktualizace systému ----------------------------------------------
"${SUDO[@]}" pacman -Syu --noconfirm

# --- nativní balíčky (CachyOS / Arch repozitáře) -----------------------
# Pozn.: řádky začínající '#' jsou ZÁMĚRNĚ vyřazené z čisté instalace.
# Na existujícím systému se nic nemaže — skript pouze doinstalovává
# chybějící balíčky (--needed). Platí i pro AUR_PACKAGES níže.
REPO_PACKAGES=(
  7zip
  accountsservice
  alacritty
  alsa-firmware
  alsa-plugins
  alsa-utils
  amd-ucode
  ark
  autoconf-archive
  awesome-terminal-fonts
  base
  base-devel
  bash-completion
  bind
  bleachbit
  bluez
  bluez-hid2hci
  bluez-libs
  bluez-obex
  bluez-utils
  btop
  btrfs-assistant
  btrfs-progs
  cachyos-drm-awaiter
  cachyos-fish-config
  cachyos-grub-theme
  cachyos-hello
  cachyos-hooks
  cachyos-kernel-manager
  cachyos-keyring
  cachyos-micro-settings
  cachyos-mirrorlist
  cachyos-niri-noctalia
  cachyos-packageinstaller
  cachyos-plymouth-bootanimation
  cachyos-plymouth-theme
  cachyos-rate-mirrors
  cachyos-settings
  cachyos-v3-mirrorlist
  cachyos-v4-mirrorlist
  cachyos-wallpapers
  cachyos-zsh-config
  cantarell-fonts
  cava
  ccache
  chatgpt-desktop-bin
  chwd
  claude-desktop
  cpupower
  cryptsetup
  cups
  czkawka-gui
  dcraw
  deskflow
  device-mapper
  diffutils
  dmidecode
  dmraid
  dnsmasq
  dosfstools
  duf
  dysk
  e2fsprogs
  efibootmgr
  efitools
  encfs
  ethtool
  exfatprogs
  f2fs-tools
  fastfetch
  ffmpegthumbnailer
  filelight
  firefox
  firefox-i18n-cs
  #flameshot
  fprintd
  fsarchiver
  ghostty
  #gimp
  git
  glances
  gnome-disk-utility
  gpu-screen-recorder
  #grsync
  grub
  grub-btrfs-support
  grub-hook
  gst-libav
  gst-plugin-pipewire
  gst-plugin-va
  gst-plugins-bad
  gst-plugins-ugly
  gtksourceview5
  gufw
  gum
  gvfs-smb
  #handbrake
  hdparm
  hplip
  hwdetect
  hwinfo
  inetutils
  input-leap
  iwd
  jfsutils
  kate
  kcalc
  kdeconnect
  kitty
  lazygit
  less
  lib32-mesa
  lib32-opencl-mesa
  lib32-vulkan-radeon
  libdvdcss
  libgsf
  libopenraw
  #libreoffice-fresh
  #libreoffice-fresh-cs
  linux-cachyos
  linux-cachyos-headers
  linux-cachyos-lts
  linux-cachyos-lts-headers
  linux-firmware
  logrotate
  lsb-release
  lsscsi
  lvm2
  man-db
  man-pages
  #mc
  mdadm
  meld
  mesa-utils
  #micro
  mission-center
  mkinitcpio
  modemmanager
  mpv
  mtools
  nano
  nano-syntax-highlighting
  nasm
  nemo
  neovim
  netctl
  networkmanager
  networkmanager-openvpn
  newsboat
  nfs-utils
  nilfs-utils
  ninja
  nm-connection-editor
  noto-fonts
  noto-fonts-cjk
  noto-fonts-emoji
  nss-mdns
  okular
  ollama
  ollama-rocm
  opencl-mesa
  opencode
  openssh
  os-prober
  pacman-contrib
  pastel
  pavucontrol
  perl
  #pinta
  pipewire-alsa
  pipewire-pulse
  pkgfile
  plocate
  plymouth
  polkit-gnome
  poppler-glib
  power-profiles-daemon
  pv
  python
  python-defusedxml
  python-packaging
  python-pysocks
  qbittorrent
  qemu-desktop
  qt5-wayland
  qt6-tools
  qt6-wayland
  realtime-privileges
  rebuild-detector
  reflector
  ripgrep
  rsync
  s-nail
  sane-airscan
  sddm
  sg3_utils
  shelly
  signal-desktop
  simple-scan
  slurp
  smartmontools
  snapper
  sof-firmware
  speedtest-cli
  steam
  strawberry
  sudo
  #superfile
  swtpm
  sysfsutils
  telegram-desktop
  termdown
  tesseract
  tesseract-data-ces
  texinfo
  tlp
  ttf-bitstream-vera
  ttf-dejavu
  ttf-jetbrains-mono-nerd
  ttf-liberation
  ttf-meslo-nerd
  ttf-nerd-fonts-symbols
  ttf-opensans
  ufw
  ufw-extras
  umbriel
  unrar
  unzip
  upower
  usb_modeswitch
  usbutils
  ventoy-bin
  vim
  virt-manager
  vlc-plugins-all
  vulkan-radeon
  w3m
  #warpinator
  wget
  which
  wine
  wireplumber
  wireshark-qt
  wpa_supplicant
  xdg-user-dirs
  xf86-video-amdgpu
  xfsprogs
  xl2tpd
  xorg-xeyes
  xorg-xhost
  xsel
  yay
  yazi
  zed
  zen-browser-bin
  zip
  zoxide
)

# --- balíčky z AUR -----------------------------------------------------
AUR_PACKAGES=(
  #ai.storyteller.artcraft-launcher
  #ai.storyteller.cadcraft
  #ai.storyteller.filmcraft
  #ai.storyteller.pdfcraft
  #ai.storyteller.photocraft
  #ai.storyteller.soundcraft
  bibata-cursor-theme-bin
  deepseek-harness-desktop
  #deckcraft-bin
  #duplicati-bin
  gnome-encfs-manager-bin
  #gridcraft-bin
  #hex-bin
  #hourglass-git
  luckybackup
  megasync-bin
  metadata
  moc-development
  #musikcube
  nomacs
  opencode-rune-bin
  pacman-backup-hook
  pacseek
  pyradio
  #revpdf-bin
  rustdesk-bin
  #scid_vs_pc
  #streamripper
  #streamtuner2
  #tributary
  wordcraft-bin
  ytdlp-gui
)

if ((${#REPO_PACKAGES[@]})); then
  "${SUDO[@]}" pacman -S --needed --noconfirm "${REPO_PACKAGES[@]}"
fi

# --- AUR helper (až po nativních balíčcích) ----------------------------
# Až tady je jisté, že je k dispozici git i base-devel pro stavbu z AUR.
AUR_HELPER=""
for h in paru yay; do
  if command -v "$h" >/dev/null 2>&1; then
    AUR_HELPER="$h"
    break
  fi
done

if [[ -z "$AUR_HELPER" ]]; then
  if "${SUDO[@]}" pacman -S --needed --noconfirm paru; then
    AUR_HELPER=paru
  elif "${SUDO[@]}" pacman -S --needed --noconfirm yay; then
    AUR_HELPER=yay
  else
    echo "paru/yay nejsou v repozitářích — stavím yay z AUR..." >&2
    tmp_yay="$(mktemp -d)"
    "${SUDO[@]}" pacman -S --needed --noconfirm git base-devel
    git clone --depth=1 https://aur.archlinux.org/yay.git "$tmp_yay/yay"
    (cd "$tmp_yay/yay" && makepkg -si --noconfirm)
    rm -rf "$tmp_yay"
    AUR_HELPER=yay
  fi
fi

# --- AUR balíčky -------------------------------------------------------
# Kvůli robustnosti: nejdřív hromadně, při chybě po jednom. Jeden
# neexistující balíček tak nezablokuje instalaci ostatních.
AUR_INSTALL_FAILED=0
if ((${#AUR_PACKAGES[@]})); then
  echo "Instalace AUR balíčků (${#AUR_PACKAGES[@]})..."
  AUR_FAILED=()
  if ! "$AUR_HELPER" -S --needed --noconfirm "${AUR_PACKAGES[@]}"; then
    echo "Hromadná instalace AUR selhala — zkouším balíček po balíčku..." >&2
    for pkg in "${AUR_PACKAGES[@]}"; do
      if ! "$AUR_HELPER" -S --needed --noconfirm "$pkg"; then
        AUR_FAILED+=("$pkg")
      fi
    done
  fi
  if ((${#AUR_FAILED[@]})); then
    echo >&2
    echo "VAROVÁNÍ: tyto AUR balíčky se nepodařilo nainstalovat:" >&2
    printf '  - %s\n' "${AUR_FAILED[@]}" >&2
    echo "Zkontroluj názvy (balíček už nemusí být v AUR) a doinstaluj ručně." >&2
    AUR_INSTALL_FAILED=1
  fi
fi

# --- Wayland + Umbriel 0.1.0 -------------------------------------------
# Umbriel je v CachyOS repozitáři jako "umbriel"; fallback AUR umbriel-git.
if ! "${SUDO[@]}" pacman -S --needed --noconfirm \
  umbriel \
  xdg-desktop-portal-umbriel \
  xdg-desktop-portal \
  xdg-desktop-portal-gtk \
  wayland wayland-protocols \
  xorg-xwayland \
  seatd \
  kitty; then
  "$AUR_HELPER" -S --needed --noconfirm umbriel-git xdg-desktop-portal-umbriel-git \
    wayland wayland-protocols xorg-xwayland seatd kitty
fi

# konfigurace Umbrielu
UMBRIEL_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel"
mkdir -p "$UMBRIEL_CFG"
if [[ ! -f "$UMBRIEL_CFG/config.toml" ]]; then
  for src in /usr/share/umbriel/config.toml /usr/share/umbriel/examples/config.toml; do
    if [[ -f "$src" ]]; then
      cp "$src" "$UMBRIEL_CFG/config.toml"
      break
    fi
  done
fi

# Kurzorové efekty pro Noctalia plugin Cursor Effects (čte shaders/community/cursor)
if [[ -d /usr/share/umbriel/effects/cursor ]]; then
  mkdir -p "$UMBRIEL_CFG/shaders/community/cursor"
  cp -an /usr/share/umbriel/effects/cursor/. "$UMBRIEL_CFG/shaders/community/cursor/"
fi

# --- zavřené víko: nikdy neuspávat ------------------------------------
# Práce na externím monitoru se zavřeným notebookem. Drop-in přežije
# aktualizace i restart systemd-logind.
"${SUDO[@]}" mkdir -p /etc/systemd/logind.conf.d
cat <<'EOF' | "${SUDO[@]}" tee /etc/systemd/logind.conf.d/90-lid-ignore.conf >/dev/null
[Login]
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
EOF
"${SUDO[@]}" systemctl reload systemd-logind 2>/dev/null || true

# --- doladění Umbriel configu (idempotentní) --------------------------
UM_CFG="$UMBRIEL_CFG/config.toml"
if [[ -f "$UM_CFG" ]]; then
  # cheatsheet se na startu neotevírá; ručně ho otevře Ctrl+Shift+U
  if grep -qE '^[[:space:]]*show_cheatsheet[[:space:]]*=' "$UM_CFG"; then
    sed -i -E 's|^[[:space:]]*show_cheatsheet[[:space:]]*=.*|show_cheatsheet = false|' "$UM_CFG"
  elif grep -qE '^\[general\]' "$UM_CFG"; then
    sed -i '/^\[general\]/a show_cheatsheet = false' "$UM_CFG"
  fi

  # na startu spouštět jen shell Noctalia (žádný terminál, wvkbd, deskflow)
  if grep -qE '^[[:space:]]*autostart[[:space:]]*=' "$UM_CFG"; then
    sed -i -E 's|^[[:space:]]*autostart[[:space:]]*=.*|autostart = ["noctalia"]|' "$UM_CFG"
  elif grep -qE '^\[general\]' "$UM_CFG"; then
    sed -i '/^\[general\]/a autostart = ["noctalia"]' "$UM_CFG"
  fi

  # zavřené víko = interní panel pryč, všechna okna na externím monitoru
  if grep -qE '^\[events\]' "$UM_CFG"; then
    grep -qE '^lid_close[[:space:]]*=' "$UM_CFG" || \
      sed -i '/^\[events\]/a lid_close = "umbriel msg output-disable eDP-1"' "$UM_CFG"
    grep -qE '^lid_open[[:space:]]*=' "$UM_CFG" || \
      sed -i '/^\[events\]/a lid_open = "umbriel msg output-enable eDP-1"' "$UM_CFG"
  else
    cat >> "$UM_CFG" <<'EOF'

[events]
lid_close = "umbriel msg output-disable eDP-1"
lid_open = "umbriel msg output-enable eDP-1"
EOF
  fi
fi

# --- grafika / ovladače (CachyOS Hardware Detection) -------------------
if command -v chwd >/dev/null 2>&1; then
  "${SUDO[@]}" chwd -a || true
fi

if [[ ${AUR_INSTALL_FAILED:-0} -eq 1 ]]; then
  echo
  echo "POZOR: instalace doběhla, ale některé AUR balíčky se nenainstalovaly" >&2
  echo "(seznam výše). Zbytek systému je hotový; chybějící balíčky doinstaluj ručně." >&2
  exit 1
fi

echo
echo "Hotovo. Restartuj počítač."
echo "Pak z displejového manažeru vyber relaci Umbriel, nebo na TTY spusť: start-umbriel"
echo "Výchozí klávesa: Mod+Enter otevře kitty, samotná Mod otevře launcher (Noctalia)."
echo "Zavřené víko notebook neuspí a interní panel se vypne (Umbriel [events])."
echo "Konfigurace: ${XDG_CONFIG_HOME:-$HOME/.config}/umbriel/config.toml"
