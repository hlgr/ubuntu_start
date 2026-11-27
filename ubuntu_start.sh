#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
parts=$PWD/intern
source "$parts/hardware.sh"
state=${XDG_STATE_HOME:-$HOME/.local/state}/legion-ubuntu-setup/v1
die() { echo "$*" >&2; exit 1; }
ask() { local reply; read -rp "$1 [j/N] " reply && [[ $reply == [jJ] ]]; }
part() { bash "$parts/$1.sh" "${@:2}"; }
step() {
    local name=$1
    shift
    [[ ! -f $state/$name ]] || return 0
    printf '\n→ %s\n' "$name"
    "$@"
    touch "$state/$name"
}
install_downloader_binary() (
    set -e
    local name=$1 url=$2
    shift 2
    target=/usr/local/bin/$name
    tmp=$(mktemp -d)
    staged=
    trap 'rm -rf -- "$tmp"; if [[ -n $staged ]]; then sudo rm -f -- "$staged"; fi' EXIT
    curl -fsSL --retry 3 "$url" -o "$tmp/$name"
    chmod 755 "$tmp/$name"
    "$tmp/$name" "$@" --version
    if [[ -x $target ]] && cmp -s "$tmp/$name" "$target"; then exit 0; fi
    sudo install -d /usr/local/bin
    staged=$(sudo mktemp "/usr/local/bin/.$name.XXXXXXXX")
    sudo install -m 755 "$tmp/$name" "$staged"
    sudo mv -fT -- "$staged" "$target"
    staged=
)
install_yt_dlp() {
    install_downloader_binary yt-dlp https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_linux --ignore-config
}
install_downloaders() {
    local release_tag
    install_yt_dlp
    release_tag=$(curl -fsSL --retry 3 https://codeberg.org/api/v1/repos/mikf/gallery-dl/releases/latest |
        python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])')
    [[ $release_tag =~ ^v[0-9]+([.][0-9]+)+$ ]] || die "Unerwartete gallery-dl-Version: $release_tag"
    install_downloader_binary gallery-dl "https://codeberg.org/mikf/gallery-dl/releases/download/$release_tag/gallery-dl.bin"
}
install_jdownloader() {
    local app=org.jdownloader.JDownloader
    if ! command -v flatpak >/dev/null; then
        sudo apt-get update --error-on=any
        sudo apt-get install -y --no-remove flatpak
    fi
    flatpak remote-add --system --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    flatpak install --system --noninteractive --or-update flathub "$app"

    python3 - "$HOME/.var/app/$app/data/jdownloader/cfg" <<'PY'
import json
import sys
import tempfile
from pathlib import Path

directory = Path(sys.argv[1])
directory.mkdir(parents=True, exist_ok=True)
config = directory / "org.jdownloader.settings.GraphicalUserInterfaceSettings.json"
settings = json.loads(config.read_text()) if config.exists() else {}
ads = (
    "bannerenabled", "specialdealsenabled", "specialdealoboomdialogvisibleonstartup",
    "premiumalertetacolumnenabled", "premiumalertspeedcolumnenabled", "premiumalerttaskcolumnenabled",
)
if any(settings.get(key) is not False for key in ads):
    settings.update(dict.fromkeys(ads, False))
    with tempfile.NamedTemporaryFile(mode="w", dir=directory, delete=False) as tmp:
        json.dump(settings, tmp, ensure_ascii=False, indent=2)
        tmp.write("\n")
    Path(tmp.name).replace(config)
PY
}
firmware() {
    local rc=0
    fwupdmgr get-devices || return $?
    fwupdmgr refresh || { rc=$?; [[ $rc == 2 ]] || return "$rc"; }
    rc=0
    fwupdmgr get-updates || { rc=$?; [[ $rc == 2 ]] || return "$rc"; }
}
restore_theme() {
    local key file
    for key in gtk-theme icon-theme cursor-theme font-name document-font-name; do
        file=$HOME/.local/state/legion-stock-gnome/$key
        if [[ ! -f $file ]]; then file=$HOME/.local/state/x1-stock-gnome/$key; fi
        if [[ -f $file ]]; then gsettings set org.gnome.desktop.interface "$key" "$(cat "$file")"; fi
    done
}
modem() {
    local list
    local -a indices
    list=$(mmcli -L)
    echo "$list"
    mapfile -t indices < <(sed -nE 's@.*Modem/([0-9]+).*@\1@p' <<<"$list")
    [[ ${#indices[@]} == 1 ]] || die 'Kein eindeutiges Modem gefunden.'
    sudo mmcli -m "${indices[0]}" --enable
}
menu() {
    local choice dir
    select choice in 'Hardware-Diagnose' 'Updates (APT, Flatpak, Snap, yt-dlp, gallery-dl)' 'Firmware prüfen' 'Firmware installieren' 'Standby testen' 'Firefox-Snap entfernen' 'Firefox-Snap installieren' 'Systemalternative x-terminal-emulator wählen' 'Stock-GNOME einrichten' 'GNOME-Design wiederherstellen' 'Tastenkürzel einrichten' 'Tastenkürzel wiederherstellen' 'APT-Sprachlisten zurücksetzen' 'Snap-Pin entfernen' 'GNOME-Paketpriorität zurücksetzen' 'Mozilla-Quelle entfernen' 'WWAN-Modem aktivieren' 'ModemManager neu starten' 'WWAN-Unlock entfernen' 'Beenden'; do
        case $REPLY in
            1) part 03-diagnose ;;
            2) sudo nala upgrade; sudo flatpak update --system; sudo snap refresh; install_downloaders ;;
            3) firmware ;;
            4) firmware; if ask 'Netzteil angeschlossen und angebotene Firmware jetzt installieren?'; then fwupdmgr update; fi ;;
            5) if ask 'Jetzt in Standby wechseln?'; then systemctl suspend; fi ;;
            6) if ask 'Firefox-DEB gestartet, Profil geprüft bzw. migriert und Firefox-Snap jetzt entfernen?'; then sudo snap remove firefox; fi ;;
            7) sudo snap install firefox ;;
            8) sudo update-alternatives --config x-terminal-emulator ;;
            9) part 08-stock-gnome ;;
            10) restore_theme ;;
            11) part 09-gnome-shortcuts ;;
            12) read -erp 'Ordner der Tastenkürzel-Sicherung (absoluter Pfad): ' dir; part 09-gnome-shortcuts --restore "$dir" ;;
            13) sudo rm -f /etc/apt/apt.conf.d/99-no-translations ;;
            14) sudo rm -f /etc/apt/preferences.d/no-snap-transitions.pref ;;
            15) gsettings reset org.gnome.software packaging-format-preference ;;
            16) if ask 'Browser bereits gewechselt und Mozilla-Updatequelle entfernen?'; then sudo rm -f /etc/apt/sources.list.d/mozilla.sources /etc/apt/preferences.d/mozilla.pref /etc/apt/keyrings/packages.mozilla.org.asc; sudo apt-get update; fi ;;
            17) if has_wwan; then modem; else echo 'Kein unterstütztes Modem erkannt.'; fi ;;
            18) if has_wwan; then sudo systemctl restart ModemManager; mmcli -L; fi ;;
            19) if has_wwan && ask 'Lenovo-Uninstaller starten?'; then part 07-wwan --uninstall; rm -f "$state/FCC-v4"; fi ;;
            20) return ;;
            *) echo 'Bitte eine Nummer aus der Liste eingeben.' ;;
        esac
    done
}
[[ $EUID != 0 ]] || die 'Im Terminal als normaler Benutzer starten.'
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 26.04 && $(dpkg --print-architecture) == amd64 ]] || die 'Dieses Paket ist für Ubuntu 26.04 LTS auf amd64 vorgesehen.'
mkdir -p "$state"
exec 9>"$state/lock"
flock -n 9 || die 'Setup läuft bereits.'
if [[ ${1:-} == --artcraft ]]; then
    part artcraft
    sudo apt-get update --error-on=any
    sudo apt-get install -y --no-remove artcraft-launcher photocraft lightcraft pdfcraft wordcraft deckcraft gridcraft
    touch "$state/ArtCraft"
    exit
fi
if [[ ${1:-} == --downloader ]]; then install_downloaders; exit; fi
if [[ ${1:-} == --yt-dlp ]]; then install_yt_dlp; exit; fi
if [[ ${1:-} == --jdownloader ]]; then install_jdownloader; exit; fi
if [[ ${1:-} == --menue ]]; then menu; exit; fi
trap 'echo "Zum Fortsetzen erneut bash ubuntu_start.sh aufrufen." >&2' ERR
betterbird=nein
threema=nein
fcc=nein
if ask 'Betterbird installieren?'; then betterbird=ja; fi
if ask 'Threema Desktop Beta installieren?'; then threema=ja; fi
if has_wwan; then
    if ask 'Lenovo FCC/SAR-Unlock mit Lenovo-Suspend-Fix installieren?'; then fcc=ja; fi
else
    echo 'Lenovo-FCC übersprungen (kein Lenovo mit T99W696 erkannt).'
fi

x1state=${XDG_STATE_HOME:-$HOME/.local/state}/x1-ubuntu-setup/v8
extra=(gnome-shell-ubuntu-extensions vanilla-gnome-desktop gnome-sushi adwaita-icon-theme gnome-backgrounds fonts-cantarell ptyxis fastfetch)
if has_wwan; then extra+=(modemmanager libmbim-utils libqmi-utils); fi
if [[ $fcc == ja ]]; then extra+=(git pciutils usbutils dmidecode); fi
x1_only=ja
if has_nvidia; then x1_only=nein; fi
if [[ -f $state/fertig-v4 || -f $state/fertig-v3 || ( -f $state/fertig && -f $state/ArtCraft && -f $state/Gaming-Pakete ) || ( -f $x1state/fertig && $x1_only == ja ) ]]; then
    extra+=(mesa-vulkan-drivers mangohud vulkan-tools mokutil libvulkan1:i386)
    if ! has_nvidia; then extra+=(mesa-vulkan-drivers:i386); fi
    if [[ -f $x1state/fertig && ! -f $state/fertig-v4 && ! -f $x1state/ArtCraft && ! -f $state/ArtCraft ]]; then
        part artcraft
        extra+=(artcraft-launcher photocraft lightcraft pdfcraft wordcraft deckcraft gridcraft)
    fi
    missing=()
    for pkg in "${extra[@]}"; do
        if [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null || true) != installed ]]; then missing+=("$pkg"); fi
    done
    if (( ${#missing[@]} )); then
        sudo apt-get update --error-on=any
        sudo apt-get install -y --no-remove --no-install-recommends "${missing[@]}"
    fi
else
    step Systempakete-v5 part systempakete "${extra[@]}"
    step Desktop-Apps-v4 part desktop-apps
    if ! (set -e; firmware); then echo 'Firmwareprüfung später über das Menü wiederholen.'; fi
fi

install_downloaders
install_jdownloader
step Spotify-v3 flatpak install --system --noninteractive -y flathub com.spotify.Client
part 08-stock-gnome
part 09-gnome-shortcuts
part desktop-profil
if [[ $betterbird == ja ]] && ! flatpak info --system eu.betterbird.Betterbird >/dev/null 2>&1; then flatpak install --system --noninteractive -y flathub eu.betterbird.Betterbird; fi
if [[ $threema == ja ]] && ! flatpak info --system ch.threema.threema-desktop >/dev/null 2>&1; then part threema; fi
if [[ $fcc == ja ]]; then step FCC-v4 part 07-wwan; fi
/usr/bin/python3 "$parts/gnome-favoriten.py"
touch "$state/fertig-v4"
echo 'Fertig. Wartungsmenü bei Bedarf mit bash ubuntu_start.sh --menue öffnen.'
if [[ -f /var/run/reboot-required ]]; then echo 'Ubuntu empfiehlt einen Neustart.'; fi
