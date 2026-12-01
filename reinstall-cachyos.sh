#!/usr/bin/env bash
# Reinstall the explicit package set recorded from this CachyOS installation.
# Review the package arrays before running on different hardware.
set -Eeuo pipefail

if [[ ${EUID} -eq 0 ]]; then
  echo "Run this as your regular user; the script calls sudo when needed." >&2
  exit 1
fi

if [[ ! -r /etc/os-release ]] || ! grep -Eq '^(ID=cachyos|ID_LIKE=.*arch)' /etc/os-release; then
  echo "This script is intended for CachyOS or an Arch-based system." >&2
  exit 1
fi

if ! command -v sudo >/dev/null 2>&1; then
  echo "sudo is required." >&2
  exit 1
fi

NATIVE_PACKAGES=(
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
  #chatgpt-desktop-bin
  chwd
  #claude-desktop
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
  flameshot
  fprintd
  fsarchiver
  ghostty
  #gimp
  git
  glances
  gnome-disk-utility
  grsync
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
  #libopenraw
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
  micro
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
  #ollama
  #ollama-rocm
  opencl-mesa
  #opencode
  openssh
  os-prober
  pacman-contrib
  pastel
  pavucontrol
  perl
  # pinta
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
  #qemu-desktop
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
  #virt-manager
  vlc-plugins-all
  vulkan-radeon
  w3m
  warpinator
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
AUR_PACKAGES=(
  #ai.storyteller.artcraft-launcher
  #ai.storyteller.cadcraft
  #ai.storyteller.filmcraft
  #ai.storyteller.pdfcraft
  #ai.storyteller.photocraft
  #ai.storyteller.soundcraft
  bibata-cursor-theme-bin
  #deckcraft-bin
  #duplicati-bin
  gnome-encfs-manager-bin
  #gridcraft-bin
  #hourglass-git
  luckybackup
  #megasync-bin
  metadata
  moc-development
  #musikcube
  nomacs
  #opencode-rune-bin
  pacman-backup-hook
  pacseek
  #pyradio
  revpdf-bin
  #rustdesk-bin
  #scid_vs_pc
  #streamripper
  #streamtuner2
  #tributary
  #wordcraft-bin
  ytdlp-gui
)

printf 'This will update the system and install %d repository packages plus %d AUR packages.\n' \
  "${#NATIVE_PACKAGES[@]}" "${#AUR_PACKAGES[@]}"
printf 'Review this script first, especially hardware-specific packages and kernels.\n'
read -r -p 'Continue? [y/N] ' answer
[[ $answer == [yY] ]] || {
  echo 'Cancelled.'
  exit 0
}

sudo pacman -Syu --needed "${NATIVE_PACKAGES[@]}"

if ((${#AUR_PACKAGES[@]})); then
  if ! command -v yay >/dev/null 2>&1; then
    echo "yay was not installed from the repository package list; install yay, then rerun this script for the AUR packages." >&2
    exit 1
  fi
  yay -S --needed "${AUR_PACKAGES[@]}"
fi

echo 'Package restoration finished.'
echo 'Restore personal files and application settings from your backup separately.'
