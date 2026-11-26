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
backup=$(mktemp -d "$HOME/gnome-shortcuts-backup-$(date +%Y%m%d-%H%M%S)-XXXXXX")
for i in "${!paths[@]}"; do dconf dump "${paths[$i]}" > "$backup/$i.dconf"; done
printf 'Sicherung: %s\n' "$backup"
for path in "${paths[@]}"; do dconf reset -f "$path"; done
set_key() {
  if gsettings list-keys "$1" | grep -Fxq "$2"; then gsettings set "$1" "$2" "$3"; else printf 'Nicht verfügbar: %s %s\n' "$1" "$2" >&2; fi
}
set_key org.gnome.mutter.keybindings toggle-tiled-left "['<Super>Left']"
set_key org.gnome.mutter.keybindings toggle-tiled-right "['<Super>Right']"
set_key org.gnome.desktop.wm.keybindings maximize "['<Super>Up']"
set_key org.gnome.desktop.wm.keybindings unmaximize "['<Super>Down', '<Alt>F5']"
set_key org.gnome.desktop.wm.keybindings switch-applications "['<Super>Tab', '<Alt>Tab']"
set_key org.gnome.desktop.wm.keybindings switch-applications-backward "['<Shift><Super>Tab', '<Shift><Alt>Tab']"
set_key org.gnome.shell.keybindings toggle-application-view "['<Super>a']"
set_key org.gnome.settings-daemon.plugins.media-keys screensaver "['<Super>l']"
printf 'Fertig. Bei Bedarf ab- und wieder anmelden.\nRückgängig: bash %q --restore %q\n' "$0" "$backup"
