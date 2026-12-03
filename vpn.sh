#!/usr/bin/env bash
set -euo pipefail
die() { echo "$*" >&2; exit 1; }
(( EUID != 0 )) || die 'Bitte als normaler Benutzer starten.'

read -rp 'VPN-Name [Rad-LB]: ' name
name=${name:-Rad-LB}
read -rp 'Server (IP oder Hostname): ' server
read -rp 'Entfernte ID: ' remote_id
read -rp 'Lokale ID [wie entfernte ID]: ' local_id
local_id=${local_id:-$remote_id}
for field in "$server" "$remote_id" "$local_id"; do
    [[ $field =~ ^[[:alnum:]@._:+-]+$ ]] || die 'Server und IDs müssen ausgefüllt sein und dürfen keine Leerzeichen oder Trennzeichen enthalten.'
done

missing=()
for pkg in network-manager-strongswan strongswan-nm remmina remmina-plugin-rdp remmina-plugin-secret; do
    if [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null || true) != installed ]]; then
        missing+=("$pkg")
    fi
done
if (( ${#missing[@]} )); then
    sudo apt-get update --error-on=any
    sudo apt-get install -y --no-remove "${missing[@]}"
fi

service=org.freedesktop.NetworkManager.strongswan
data="address=$server,method=psk,local-identity=$local_id,remote-identity=$remote_id,virtual=yes,password-flags=1"
profiles=$(nmcli -g NAME --escape no connection show)
count=$(grep -Fxc -- "$name" <<<"$profiles" || true)
case $count in
    0)
        nmcli connection add type vpn con-name "$name" ifname '*' \
            vpn.service-type "$service" vpn.data "$data" \
            connection.permissions "user:$(id -un)" connection.autoconnect no proxy.method none
        ;;
    1)
        [[ $(nmcli -g connection.type connection show id "$name") == vpn ]] &&
            [[ $(nmcli -g vpn.service-type connection show id "$name") == "$service" ]] ||
            die 'Der Name ist bereits für eine andere Verbindung vergeben.'
        nmcli connection modify id "$name" +vpn.data "$data" proxy.method none
        ;;
    *) die 'Mehrere gleichnamige Profile gefunden. Bitte zuerst eindeutig benennen.' ;;
esac
echo "VPN $name eingerichtet. Beim Verbinden in GNOME das Shared Secret als Passwort eingeben."
