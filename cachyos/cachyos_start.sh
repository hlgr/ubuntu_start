#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
source intern/hardware.sh
source intern/helpers.sh
die() { echo "$*" >&2; exit 1; }
ask() { local a; read -rp "$1 [j/N] " a && [[ $a == [jJyY] ]]; }
installed() { pacman -Qq "$1" >/dev/null 2>&1; }
sync_pkgs() { sudo pacman -Syu --needed "$@"; }
flathub() { sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; }
fp() { flatpak install --system --noninteractive --or-update "$@"; }
jd() {
    fp flathub org.jdownloader.JDownloader || return 1
    /usr/bin/python intern/jdownloader.py "$HOME/.var/app/org.jdownloader.JDownloader/data/jdownloader/cfg"
}
artcraft() {
    sudo flatpak remote-add --system --if-not-exists artcraft-oci https://getartcraft.com/artcraft-oci.flatpakrepo || return 1
    fp artcraft-oci ai.storyteller.{artcraft-launcher,photocraft,lightcraft,pdfcraft,wordcraft,deckcraft,gridcraft}
}
chatgpt() (
    installed chatgpt-bin && return 0
    file=$(mktemp) || return 1
    trap 'rm -f "$file"' EXIT
    curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "$file" https://persistent.oaistatic.com/codex-app-prod/linux/install-arch.sh || return 1
    sudo bash "$file"
)
helper() {
    local h
    for h in paru yay; do
        if command -v "$h" >/dev/null; then echo "$h"; return 0; fi
    done
    return 1
}
community() {
    local h
    installed "$1" && return 0
    if pacman -Si "$1" >/dev/null 2>&1; then sync_pkgs "$1"; return; fi
    h=$(helper) || { echo "Für $1 bitte paru oder yay installieren."; return 1; }
    sync_pkgs base-devel git || return 1
    "$h" -S --needed "$1"
}
nord() {
    community nordvpn-gui || return 1
    sudo systemctl enable --now nordvpnd.service || return 1
    if ! id -nG | tr ' ' '\n' | grep -Fx nordvpn >/dev/null; then
        sudo usermod -aG nordvpn "$(id -un)" || return 1
    fi
    echo 'Nach erneuter Anmeldung nordvpn login ausführen.'
}
fcc() {
    has_wwan || return 1
    community lenovo-wwan-unlock || return 1
    sudo systemctl enable --now lenovo-cfgservice.service || return 1
    echo 'Nach Erstinstallation neu starten und mmcli -L prüfen.'
}
update() {
    local h
    if h=$(helper); then "$h" -Syu; else sync_pkgs; echo 'Fremdpakete separat prüfen (pacman -Qm).'; fi
    flatpak update --system
    flatpak update --user
}
menu() {
    local choice
    select choice in Diagnose Updates Firmwareprüfung Firmwareupdate Standby Desktop Wiederherstellen Modem ModemManager-Neustart WWAN-Paket-entfernen Ende; do
        case "$choice" in
            Diagnose) bash intern/diagnose.sh ;;
            Updates) update ;;
            Firmwareprüfung) firmware ;;
            Firmwareupdate) firmware; if ask 'Netzteil angeschlossen und Firmware installieren?'; then fwupdmgr update; fi ;;
            Standby) if ask 'Jetzt schlafen legen?'; then systemctl suspend; fi ;;
            Desktop) bash intern/desktop.sh ;;
            Wiederherstellen) bash intern/desktop.sh --restore ;;
            Modem) modem ;;
            ModemManager-Neustart) sudo systemctl restart ModemManager; mmcli -L ;;
            WWAN-Paket-entfernen) if installed lenovo-wwan-unlock && ask 'Lenovo-Unlock entfernen?'; then sudo systemctl disable --now lenovo-cfgservice.service; sudo pacman -R lenovo-wwan-unlock; fi ;;
            Ende) return ;;
        esac
    done
}
packages=(git curl gnupg pciutils usbutils iw fwupd mokutil mesa-utils libva-utils vulkan-tools
    fastfetch cifs-utils nfs-utils flatpak firefox firefox-i18n-de nextcloud-client nautilus-python
    gnome-tweaks gnome-software gnome-terminal gnome-shell-extension-appindicator sushi showtime
    adwaita-icon-theme gnome-backgrounds cantarell-fonts ptyxis xdg-terminal-exec xdg-utils
    python-gobject dconf ffmpeg gst-libav gst-plugins-good gst-plugins-bad gst-plugins-ugly
    yt-dlp yt-dlp-ejs deno gallery-dl mesa lib32-mesa vulkan-icd-loader lib32-vulkan-icd-loader
    mangohud lib32-mangohud steam)
for dev in /sys/bus/pci/devices/*; do
    [[ -r $dev/class && $(<"$dev/class") == 0x03* ]] || continue
    case $(<"$dev/vendor") in
        0x8086) packages+=(intel-media-driver vulkan-intel lib32-vulkan-intel) ;;
        0x1002) packages+=(vulkan-radeon lib32-vulkan-radeon) ;;
        0x10de) packages+=(nvidia-utils lib32-nvidia-utils nvidia-prime) ;;
    esac
done
if [[ " ${packages[*]} " != *" vulkan-radeon "* ]] && [[ ${AMD_EGPU:-0} == 1 ]]; then
    packages+=(vulkan-radeon lib32-vulkan-radeon)
fi
if has_wwan; then packages+=(modemmanager libmbim libqmi dmidecode); fi
case ${1:-} in
    --help|-h) echo 'bash cachyos_start.sh [--check|--menue|--artcraft|--downloader|--yt-dlp|--jdownloader|--chatgpt|--desktop]'; exit ;;
    --check)
        printf 'Geplante Pakete: %s\n' "${packages[*]}"
        command -v pacman >/dev/null || die 'Für die Paketprüfung auf Arch/CachyOS starten.'
        pacman -Si "${packages[@]}" >/dev/null
        echo 'Alle Pakete in lokalen Synchronisationsdatenbanken gefunden.'
        exit ;;
esac
(( EUID != 0 )) || die 'Als normaler Benutzer starten.'
[[ ( -f /etc/arch-release || -f /etc/cachyos-release ) && $(uname -m) == x86_64 ]] || die 'Arch/CachyOS x86_64 erforderlich.'
state=${XDG_STATE_HOME:-$HOME/.local/state}/cachyos-start
mkdir -p "$state"
exec 9>"$state/lock"
flock -n 9 || die 'Setup läuft bereits.'
case ${1:-} in
    --menue) menu; exit ;;
    --artcraft) sync_pkgs flatpak; flathub; artcraft; exit ;;
    --downloader) sync_pkgs yt-dlp yt-dlp-ejs deno gallery-dl ffmpeg; exit ;;
    --yt-dlp) sync_pkgs yt-dlp yt-dlp-ejs deno ffmpeg; exit ;;
    --jdownloader) sync_pkgs flatpak; flathub; jd; exit ;;
    --chatgpt) chatgpt; exit ;;
    --desktop) bash intern/desktop.sh; exit ;;
    '') ;;
    *) die 'Unbekannte Option. Siehe --help.' ;;
esac
desktop=${XDG_CURRENT_DESKTOP:-}
[[ ${desktop^^} == *GNOME* ]] || die 'Bitte in GNOME starten.'
pacman-conf --repo-list | grep -Fx multilib >/dev/null || die 'Für Steam zuerst [multilib] in /etc/pacman.conf aktivieren.'
apps=(com.rtosta.zapzap org.equicord.equibop com.bambulab.BambuStudio org.videolan.VLC com.spotify.Client)
extras=()
if ask 'Betterbird installieren?'; then apps+=(eu.betterbird.Betterbird); fi
if ask 'Threema installieren?'; then extras+=(threema); fi
if ask 'ChatGPT mit offiziellem OpenAI-Installer und Pacman-Quelle einrichten?'; then extras+=(chatgpt); fi
if ask 'ArtCraft inklusive sechs Apps als Flatpaks installieren?'; then extras+=(artcraft); fi
if ask 'NordVPN mit GUI installieren (ggf. AUR)?'; then extras+=(nord); fi
if has_wwan && ask 'Lenovo FCC/SAR-Paket installieren (ggf. AUR)?'; then extras+=(fcc); fi
sync_pkgs "${packages[@]}"
if has_wwan; then sudo systemctl enable --now ModemManager.service; fi
if has_nvidia && ! modinfo nvidia >/dev/null 2>&1; then
    echo 'NVIDIA-Modul für laufenden Kernel fehlt. Nach Neustart nvidia-smi und ggf. CachyOS-Hardwareerkennung (chwd) prüfen.' >&2
fi
flathub
failed=()
for app in "${apps[@]}"; do fp flathub "$app" || failed+=("$app"); done
jd || failed+=(JDownloader)
threema() {
    flatpak info --system ch.threema.threema-desktop >/dev/null 2>&1 || bash intern/threema.sh
}
for extra in "${extras[@]}"; do "$extra" || failed+=("$extra"); done
bash intern/desktop.sh
firmware || echo 'Firmwareprüfung später im Menü wiederholen.'
if (( ${#failed[@]} )); then die "Fehlgeschlagen, beim nächsten Lauf erneut auswählen: ${failed[*]}"; fi
echo 'Fertig. Bitte neu anmelden, nach Treiber- oder WWAN-Installation neu starten.'
