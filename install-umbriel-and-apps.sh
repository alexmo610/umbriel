#!/usr/bin/env bash
# Obnova systému: Umbriel + vsichni explicitne nainstalovane programy (stav k 2026-11-27).
# CachyOS / Arch Linux. Zdroj: pacman -Qqe (zavislosti se doinstaluji automaticky).
# Pouziti:  ./install-umbriel-and-apps.sh [--dry-run]
set -Eeuo pipefail

DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1
FAILED=()

say() { printf '[*] %s\n' "$*"; }
warn() { printf '[!] %s\n' "$*" >&2; }

NATIVE_PKGS=(
  'accountsservice'
  #'alacritty'
  'alsa-firmware'
  'alsa-plugins'
  'alsa-utils'
  'amd-ucode'
  'ark'
  'autoconf-archive'
  'awesome-terminal-fonts'
  'base'
  'base-devel'
  'bash-completion'
  'bind'
  'bleachbit'
  'bluez'
  'bluez-hid2hci'
  'bluez-libs'
  'bluez-obex'
  'bluez-utils'
  'btop'
  'btrfs-assistant'
  'btrfs-progs'
  'cachyos-fish-config'
  'cachyos-grub-theme'
  'cachyos-hello'
  'cachyos-hooks'
  'cachyos-kernel-manager'
  'cachyos-keyring'
  'cachyos-micro-settings'
  'cachyos-mirrorlist'
  'cachyos-niri-noctalia'
  'cachyos-packageinstaller'
  'cachyos-plymouth-bootanimation'
  'cachyos-plymouth-theme'
  'cachyos-rate-mirrors'
  'cachyos-settings'
  'cachyos-v3-mirrorlist'
  'cachyos-v4-mirrorlist'
  'cachyos-wallpapers'
  'cachyos-zsh-config'
  'cantarell-fonts'
  'cava'
  'ccache'
  'cpupower'
  'cryptsetup'
  'cups'
  'czkawka-gui'
  'dcraw'
  'deskflow'
  'device-mapper'
  'diffutils'
  'dmidecode'
  'dmraid'
  'dnsmasq'
  'dosfstools'
  'duf'
  'dysk'
  'efibootmgr'
  'efitools'
  'encfs'
  'ethtool'
  'exfatprogs'
  'e2fsprogs'
  'fastfetch'
  'ffmpegthumbnailer'
  'filelight'
  'firefox'
  'firefox-i18n-cs'
  #'flameshot'
  'fprintd'
  'fsarchiver'
  'f2fs-tools'
  'ghostty'
  #'gimp'
  'git'
  'glances'
  'gnome-disk-utility'
  'grsync'
  'grub'
  'grub-btrfs-support'
  'grub-hook'
  'gst-libav'
  'gst-plugin-pipewire'
  'gst-plugins-bad'
  'gst-plugins-ugly'
  'gst-plugin-va'
  'gtksourceview5'
  'gufw'
  'gum'
  'gvfs-smb'
  #'handbrake'
  'hdparm'
  'hplip'
  'hwdetect'
  'hwinfo'
  'chwd'
  'inetutils'
  'input-leap'
  'iwd'
  'jfsutils'
  'kate'
  'kcalc'
  #'kdeconnect'
  'kitty'
  'lazygit'
  'less'
  'libdvdcss'
  'libgsf'
  'libopenraw'
  'libreoffice-fresh'
  'libreoffice-fresh-cs'
  'lib32-mesa'
  'lib32-opencl-mesa'
  'lib32-vulkan-radeon'
  'linux-cachyos'
  'linux-cachyos-headers'
  'linux-cachyos-lts'
  'linux-cachyos-lts-headers'
  'linux-firmware'
  'logrotate'
  'lsb-release'
  'lsscsi'
  'lvm2'
  'man-db'
  'man-pages'
  'mc'
  'mdadm'
  'meld'
  'mesa-utils'
  'micro'
  'mission-center'
  'mkinitcpio'
  'modemmanager'
  'mpv'
  'mtools'
  'nano'
  'nano-syntax-highlighting'
  'nasm'
  'nemo'
  'neovim'
  'netctl'
  'networkmanager'
  'networkmanager-openvpn'
  'newsboat'
  'nfs-utils'
  'nilfs-utils'
  'ninja'
  'nm-connection-editor'
  'noto-fonts'
  'noto-fonts-cjk'
  'noto-fonts-emoji'
  'nss-mdns'
  'okular'
  'opencl-mesa'
  'opencode'
  'openssh'
  'os-prober'
  'pacman-contrib'
  'pastel'
  'pavucontrol'
  'perl'
  'pinta'
  'pipewire-alsa'
  'pipewire-pulse'
  'pkgfile'
  'plocate'
  'plymouth'
  'polkit-gnome'
  'poppler-glib'
  'power-profiles-daemon'
  'pv'
  'python'
  'python-defusedxml'
  'python-packaging'
  'qbittorrent'
  'qemu-desktop'
  'qt5-wayland'
  'qt6-tools'
  'qt6-wayland'
  'realtime-privileges'
  'rebuild-detector'
  'reflector'
  'ripgrep'
  'rsync'
  'sane-airscan'
  'sddm'
  'sg3_utils'
  'shelly'
  'signal-desktop'
  'simple-scan'
  'smartmontools'
  's-nail'
  'snapper'
  'sof-firmware'
  'speedtest-cli'
  'steam'
  'strawberry'
  'sudo'
  #'superfile'
  'swtpm'
  'sysfsutils'
  'telegram-desktop'
  'termdown'
  'texinfo'
  'tlp'
  'ttf-bitstream-vera'
  'ttf-dejavu'
  'ttf-jetbrains-mono-nerd'
  'ttf-liberation'
  'ttf-meslo-nerd'
  'ttf-nerd-fonts-symbols'
  'ttf-opensans'
  'ufw'
  'ufw-extras'
  'unrar'
  'unzip'
  'upower'
  'usb_modeswitch'
  'usbutils'
  'ventoy-bin'
  'vim'
  'virt-manager'
  'vlc-plugins-all'
  'vulkan-radeon'
  'warpinator'
  'wget'
  'which'
  'wine'
  'wireplumber'
  #'wireshark-qt'
  'wpa_supplicant'
  'w3m'
  'xdg-user-dirs'
  'xfsprogs'
  'xf86-video-amdgpu'
  'xl2tpd'
  'xorg-xeyes'
  'xorg-xhost'
  'xsel'
  'yay'
  'yazi'
  #'zed'
  'zen-browser-bin'
  'zip'
  'zoxide'
  '7zip'
)

AUR_PKGS=(
  'ai.storyteller.photocraft'
  'bibata-cursor-theme-bin'
  'duplicati-bin'
  'gnome-encfs-manager-bin'
  # 'hourglass-git'
  'luckybackup'
  'megasync-bin'
  'metadata'
  'moc-development'
  #'musikcube'
  'nomacs'
  'pacman-backup-hook'
  'pacseek'
  'pdfcraft-bin'
  'pyradio'
  'revpdf-bin'
  'rustdesk-bin'
  #'scid_vs_pc'
  #'streamripper'
  #'streamtuner2'
  #'tributary'
  'ytdlp-gui'
)

install_one() {
  # $1 = balicek, $2 = 'pacman' nebo 'yay'
  local pkg="$1" tool="$2"
  if ((DRY_RUN)); then
    printf '[dry-run] %s -S --needed --noconfirm %s\n' "$tool" "$pkg"
    return 0
  fi
  if [[ "$tool" == 'pacman' ]]; then
    sudo pacman -S --needed --noconfirm "$pkg" || FAILED+=("$pkg")
  else
    yay -S --needed --noconfirm "$pkg" || FAILED+=("$pkg")
  fi
}

ensure_yay() {
  command -v yay >/dev/null 2>&1 && return 0
  say 'Instaluji AUR helper yay ...'
  if ((DRY_RUN)); then
    printf '[dry-run] sudo pacman -S --needed --noconfirm base-devel git yay\n'
    return 0
  fi
  sudo pacman -S --needed --noconfirm base-devel git
  if pacman -Si yay >/dev/null 2>&1; then
    sudo pacman -S --needed --noconfirm yay
  else
    local tmp
    tmp=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$tmp/yay"
    (cd "$tmp/yay" && makepkg -si --noconfirm)
    rm -rf "$tmp"
  fi
}

install_umbriel() {
  say 'Instaluji Umbriel ...'
  if ((DRY_RUN)); then
    printf '[dry-run] sudo pacman -S --needed --noconfirm umbriel  (fallback: yay -S umbriel-git)\n'
    return 0
  fi
  if pacman -Si umbriel >/dev/null 2>&1; then
    install_one umbriel pacman
  else
    warn "Balicek 'umbriel' neni v repozitarich, pouzivam AUR 'umbriel-git'."
    ensure_yay
    install_one umbriel-git yay
  fi
}

install_batch() {
  local tool="$1"
  shift
  local pkgs=("$@")
  say "${tool}: ${#pkgs[@]} balicku ..."
  if ((DRY_RUN)); then
    printf '[dry-run] %s -S --needed --noconfirm %s\n' "$tool" "${pkgs[*]}"
    return 0
  fi
  if [[ "$tool" == 'pacman' ]]; then
    if sudo pacman -S --needed --noconfirm "${pkgs[@]}"; then return 0; fi
  else
    if yay -S --needed --noconfirm "${pkgs[@]}"; then return 0; fi
  fi
  warn 'Hromadna instalace selhala, zkousim balicky jednotlive ...'
  local p
  for p in "${pkgs[@]}"; do install_one "$p" "$tool"; done
}

verify() {
  ((DRY_RUN)) && return 0
  local missing=()
  local p
  for p in "${NATIVE_PKGS[@]}" "${AUR_PKGS[@]}"; do
    pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p")
  done
  command -v umbriel >/dev/null 2>&1 || missing+=("umbriel (binarka)")
  if ((${#missing[@]})); then
    warn "Nenainstalovano (${#missing[@]}): ${missing[*]}"
    exit 1
  fi
  say 'Overeni OK: vsechny balicky i Umbriel jsou pritomne.'
}

main() {
  command -v pacman >/dev/null 2>&1 || {
    warn 'Tento skript je pro Arch/CachyOS (pacman).'
    exit 1
  }
  say "Nativnich balicku: ${#NATIVE_PKGS[@]}, AUR balicku: ${#AUR_PKGS[@]}, dry-run: $DRY_RUN"
  if ((! DRY_RUN)); then
    sudo -v
    printf 'Instalovat vyse uvedene balicky? [y/N] '
    local ans
    read -r ans || exit 0
    [[ "$ans" =~ ^[Yy]$ ]] || {
      say 'Zruseno uzivatelem.'
      exit 0
    }
    say 'Aktualizuji system ...'
    sudo pacman -Syu --noconfirm
  fi

  install_umbriel
  install_batch pacman "${NATIVE_PKGS[@]}"
  ensure_yay
  install_batch yay "${AUR_PKGS[@]}"
  verify

  if ((${#FAILED[@]})); then
    warn "Selhane balicky (${#FAILED[@]}): ${FAILED[*]}"
    exit 1
  fi
  say 'Hotovo.'
}

main "$@"
