#!/usr/bin/env bash
set -eu
ref=https://releases.threema.ch/flatpak/threema-desktop/ch.threema.threema-desktop.flatpakref
if sudo flatpak install --system -y --from "$ref"; then exit 0; fi
remotes=$(flatpak remotes --system --columns=name)
grep -Fxq threema-desktop <<<"$remotes" || exit 1
origins=$(flatpak list --system --columns=origin)
if grep -Fxq threema-desktop <<<"$origins"; then
    echo 'Installierte Flatpaks verwenden diesen Remote. Bitte Fehlerausgabe prüfen.'
    exit 1
fi
read -rp 'Ungenutzten System-Remote threema-desktop entfernen und erneut versuchen? [j/N] ' answer
[[ $answer == [jJ] ]] || exit 1
sudo flatpak remote-delete --system threema-desktop
sudo flatpak install --system -y --from "$ref"
