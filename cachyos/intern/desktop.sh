#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
backup=${XDG_STATE_HOME:-$HOME/.local/state}/cachyos-start/gnome
mkdir -p "$backup"
if [[ ${1:-} == --restore ]]; then
    for file in "$backup"/org.*/*; do
        [[ -f $file ]] || continue
        schema=$(basename "$(dirname "$file")")
        gsettings set "$schema" "${file##*/}" "$(cat "$file")"
    done
    echo 'Gesicherte GNOME-Werte wiederhergestellt.'
    exit
fi
save() {
    local file="$backup/$1/$2" old
    mkdir -p "$backup/$1"
    if [[ ! -f $file ]]; then
        old=$(gsettings get "$1" "$2")
        printf '%s\n' "$old" > "$file"
    fi
}
set_key() {
    if gsettings list-keys "$1" | grep -Fx "$2" >/dev/null; then
        save "$1" "$2"
        gsettings set "$1" "$2" "$3"
    else echo "Übersprungen: $1 $2"; fi
}
for key in gtk-theme icon-theme cursor-theme; do set_key org.gnome.desktop.interface "$key" Adwaita; done
for key in font-name document-font-name; do set_key org.gnome.desktop.interface "$key" 'Cantarell 11'; done
set_key org.gnome.mutter edge-tiling true
source ./keys.sh
for key in favorite-apps enabled-extensions disabled-extensions disable-user-extensions; do save org.gnome.shell "$key"; done
save org.gnome.desktop.peripherals.touchpad natural-scroll
bash desktop-profil.sh
/usr/bin/python gnome-favoriten.py
xdg-settings set default-web-browser firefox.desktop
