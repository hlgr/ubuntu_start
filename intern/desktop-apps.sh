#!/usr/bin/env bash
set -euo pipefail
gsettings set org.gnome.software packaging-format-preference "['deb', 'flatpak:flathub', 'flatpak', 'snap']"
xdg-settings set default-web-browser firefox.desktop
if getent group nordvpn >/dev/null; then sudo usermod -aG nordvpn "$(id -un)"; fi
sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --system --noninteractive -y flathub com.rtosta.zapzap org.equicord.equibop com.bambulab.BambuStudio org.videolan.VLC
