#!/usr/bin/env bash
set -euo pipefail
source /etc/os-release
[[ "$ID" == ubuntu && "$(uname -m)" == x86_64 ]] || { echo 'Nur Ubuntu amd64 vorgesehen.'; exit 1; }
repo="$HOME/Downloads/lenovo-wwan-unlock-v4.0.0"
if [[ ${1:-} == --uninstall ]]; then
  cd "$repo"
  bash ./fcc_unlock_uninstall.sh
  exit
fi
for pkg in lenovo-fccunlock lenovo-cfgservice; do
  if [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null || true) == installed ]]; then
    echo "$pkg ist installiert. Nicht mit GitHub-Installer mischen. Erst Paketbestand prüfen und ggf. deinstallieren."; exit 1
  fi
done
mkdir -p "$HOME/Downloads"
if ! lspci -n -d 17cb:0308 | grep -q .; then
  echo 'T99W696 (17cb:0308) nicht erkannt. BIOS/WWAN prüfen.'; exit 1
fi
if [[ ! -e "$repo" ]]; then
  git clone --depth 1 --branch v4.0.0 https://github.com/lenovo/lenovo-wwan-unlock.git "$repo"
fi
cd "$repo"
[[ $(git remote get-url origin) == https://github.com/lenovo/lenovo-wwan-unlock.git && $(git rev-parse --short=7 HEAD) == 2d0bc9e && -z $(git status --porcelain) ]] || { echo 'Repository weicht vom erwarteten unveränderten Release ab.'; exit 1; }
# Lenovo's installer also runs its own suspend fix. Do not add custom overrides.
echo 'Lenovo v4.0.0 installiert FCC/SAR und führt auch den Lenovo-eigenen Suspend-Fix aus.'
bash ./fcc_unlock_setup.sh
echo 'Installation beendet. Ausgabe auf Fehler prüfen, dann sudo reboot und mmcli -L.'
