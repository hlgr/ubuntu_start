#!/usr/bin/env bash
set -euo pipefail
if (( EUID == 0 )); then echo 'Als normaler Benutzer starten, nicht mit sudo.'; exit 1; fi
# Benutzerwerte sichern, damit die bisherige Optik wiederherstellbar bleibt.
backup="$HOME/.local/state/legion-stock-gnome"
if [[ -d $HOME/.local/state/x1-stock-gnome && ! -d $backup ]]; then backup=$HOME/.local/state/x1-stock-gnome; fi
mkdir -p "$backup"
for key in gtk-theme icon-theme cursor-theme font-name document-font-name; do
    if [[ ! -f "$backup/$key" ]]; then
        gsettings get org.gnome.desktop.interface "$key" > "$backup/$key"
    fi
done
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
gsettings set org.gnome.desktop.interface icon-theme 'Adwaita'
gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'
gsettings set org.gnome.desktop.interface font-name 'Cantarell 11'
gsettings set org.gnome.desktop.interface document-font-name 'Cantarell 11'
gsettings set org.gnome.mutter edge-tiling true
echo 'Abmelden, am GDM-Anmeldebildschirm Benutzer auswählen, Zahnrad → GNOME wählen und anmelden.'
echo 'Ubuntu-Sitzung bleibt erhalten. Bei Bedarf dort wieder anmelden; Theme-Werte sind gesichert.'
