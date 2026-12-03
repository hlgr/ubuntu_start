#!/usr/bin/env bash
set -euo pipefail
die() { echo "$*" >&2; exit 1; }
(( EUID != 0 )) || die 'Bitte als normaler Benutzer starten.'

config="$HOME/Nextcloud/Praxis Dokumente/vpn.conf"
[[ -r $config ]] || die "Konfiguration fehlt oder ist nicht lesbar: $config"

missing=()
for pkg in network-manager-strongswan strongswan-nm python3-dbus remmina remmina-plugin-rdp remmina-plugin-secret; do
    if [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null || true) != installed ]]; then
        missing+=("$pkg")
    fi
done
if (( ${#missing[@]} )); then
    sudo apt-get update --error-on=any
    sudo apt-get install -y --no-remove "${missing[@]}"
fi

/usr/bin/python3 - "$config" <<'PY'
import configparser
import os
import pwd
import sys
import uuid
import dbus

config = configparser.ConfigParser(interpolation=None, delimiters=("=",))
try:
    with open(sys.argv[1], encoding="utf-8-sig") as stream:
        config.read_file(stream)
    vpn = config["vpn"]
    for key in ("name", "server", "remote_id", "local_id"):
        if not vpn[key] or "\n" in vpn[key]:
            raise ValueError
    for key, expected in {"type": "ikev2", "authentication": "psk",
                          "user_authentication": "none", "proxy": "none"}.items():
        if vpn[key].lower() != expected:
            raise SystemExit(f"Dieses Skript unterstützt nur {key} = {expected}.")
    if vpn.getboolean("certificate", fallback=False):
        raise SystemExit("Dieses Profil verwendet einen gemeinsamen Schlüssel.")
    virtual = vpn.getboolean("virtual_ip", fallback=True)
    auto = vpn.getboolean("autoconnect", fallback=False)
    secret = vpn.get("shared_secret", "")
except (configparser.Error, KeyError, ValueError, OSError):
    raise SystemExit("vpn.conf prüfen: Abschnitt [vpn], Pflichtfelder und Schreibweise.")
if secret and len(secret.encode()) < 20:
    raise SystemExit("Shared Secret muss mindestens 20 Byte lang sein.")

bus = dbus.SystemBus()
nm = "org.freedesktop.NetworkManager"
def interface(path, suffix):
    return dbus.Interface(bus.get_object(nm, path), nm + suffix)

manager = interface("/org/freedesktop/NetworkManager/Settings", ".Settings")
service = nm + ".strongswan"
name = vpn["name"]
user = pwd.getpwuid(os.getuid()).pw_name
existing = None
profile = {"connection": {"id": name, "uuid": str(uuid.uuid4()), "type": "vpn",
                          "permissions": dbus.Array([f"user:{user}:"], signature="s")}}
for path in manager.ListConnections():
    connection = interface(path, ".Settings.Connection")
    settings = connection.GetSettings()
    if settings["connection"]["id"] != name:
        continue
    if existing is not None or settings.get("vpn", {}).get("service-type") != service:
        raise SystemExit("Profilname mehrdeutig oder bereits anderweitig belegt.")
    existing, profile = connection, settings

profile["connection"]["autoconnect"] = dbus.Boolean(auto)
profile.setdefault("proxy", {})["method"] = dbus.Int32(0)
options = profile.setdefault("vpn", {})
options["service-type"] = service
data = dict(options.get("data", {}))
data.update({"address": vpn["server"], "method": "psk",
             "local-identity": vpn["local_id"], "remote-identity": vpn["remote_id"],
             "virtual": "yes" if virtual else "no", "password-flags": "0" if secret else "1"})
options["data"] = dbus.Dictionary(data, signature="ss")
if secret:
    options["secrets"] = dbus.Dictionary({"password": secret}, signature="ss")
if existing is None:
    manager.AddConnection(profile)
else:
    existing.Update(profile)
print(f"VPN {name} eingerichtet. Verbindung über GNOME starten.")
PY
