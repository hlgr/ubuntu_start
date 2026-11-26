#!/usr/bin/env bash
set -euo pipefail
if (( EUID == 0 )); then echo 'Bitte ohne sudo in GNOME ausführen.' >&2; exit 1; fi
for cmd in dconf gsettings; do command -v "$cmd" >/dev/null || { echo "$cmd fehlt" >&2; exit 1; }; done
paths=(/org/gnome/desktop/wm/keybindings/ /org/gnome/mutter/keybindings/ /org/gnome/shell/keybindings/ /org/gnome/settings-daemon/plugins/media-keys/)
if [[ ${1:-} == --restore ]]; then
  backup=${2:?Bitte Sicherungsordner angeben}
  for i in "${!paths[@]}"; do [[ -f "$backup/$i.dconf" ]] || { echo 'Sicherung unvollständig' >&2; exit 1; }; done
  for i in "${!paths[@]}"; do dconf reset -f "${paths[$i]}"; dconf load "${paths[$i]}" < "$backup/$i.dconf"; done
  echo 'Tastenkürzel wiederhergestellt.'; exit 0
fi
[[ $# == 0 ]] || { echo 'Aufruf: ohne Argumente oder --restore ORDNER' >&2; exit 1; }
set_key() {
  if gsettings list-keys "$1" | grep -Fx "$2" >/dev/null; then gsettings set "$1" "$2" "$3"; else printf 'Nicht verfügbar: %s %s\n' "$1" "$2" >&2; fi
}
set_key org.gnome.mutter.keybindings toggle-tiled-left "['<Super>Left']"
set_key org.gnome.mutter.keybindings toggle-tiled-right "['<Super>Right']"
set_key org.gnome.desktop.wm.keybindings maximize "['<Super>Up']"
set_key org.gnome.desktop.wm.keybindings unmaximize "['<Super>Down', '<Alt>F5']"
set_key org.gnome.desktop.wm.keybindings switch-applications "['<Super>Tab', '<Alt>Tab']"
set_key org.gnome.desktop.wm.keybindings switch-applications-backward "['<Shift><Super>Tab', '<Shift><Alt>Tab']"
set_key org.gnome.shell.keybindings toggle-application-view "['<Super>a']"
set_key org.gnome.settings-daemon.plugins.media-keys screensaver "['<Super>l']"
echo 'GNOME-Tastenkürzel gesetzt.'
