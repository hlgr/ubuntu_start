#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if (( EUID == 0 )); then echo 'Als normaler Benutzer starten, nicht mit sudo.'; exit 1; fi
key=$(mktemp); trap 'rm -f "$key"' EXIT
wget -qO "$key" https://packages.mozilla.org/apt/repo-signing-key.gpg
fingerprint=$(gpg --batch --show-keys --with-colons "$key" | awk -F: '$1=="fpr" && !seen++ {print $10}')
[[ "$fingerprint" == 35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3 ]] || { echo 'Mozilla-Schlüssel unerwartet; abbrechen.'; exit 1; }
sudo install -d -m 0755 /etc/apt/keyrings
sudo install -m 0644 "$key" /etc/apt/keyrings/packages.mozilla.org.asc
sudo install -m 0644 mozilla.sources /etc/apt/sources.list.d/mozilla.sources
sudo install -m 0644 mozilla.pref no-snap-transitions.pref /etc/apt/preferences.d/
sudo install -m 0644 99-no-translations /etc/apt/apt.conf.d/
