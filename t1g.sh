#!/usr/bin/env bash
# Auf dem ThinkPad T1g Gen 9 einmal mit bash t1g.sh ausführen.
set -euo pipefail

if [[ $(cat /sys/class/dmi/id/product_version) != 'ThinkPad T1g Gen 9' ]]; then
    echo 'Dieses Skript ist für das ThinkPad T1g Gen 9 vorgesehen.' >&2
    exit 1
fi

port=/sys/bus/pci/devices/0000:00:1c.4
if [[ ! -e $port/power/wakeup || $(<"$port/vendor") != 0x8086 || $(<"$port/device") != 0xe33c ]]; then
    echo 'Der erwartete Intel-PCIe-Port RP05 wurde nicht gefunden.' >&2
    exit 1
fi

hook=$(mktemp)
trap 'rm -f -- "$hook"' EXIT
cat > "$hook" <<'HOOK'
#!/bin/sh
[ "$1" = pre ] || exit 0
[ "$(cat /sys/class/dmi/id/product_version)" = 'ThinkPad T1g Gen 9' ] || exit 0
port=/sys/bus/pci/devices/0000:00:1c.4
[ -w "$port/power/wakeup" ] || exit 0
[ "$(cat "$port/vendor")" = 0x8086 ] && [ "$(cat "$port/device")" = 0xe33c ] || exit 0
echo disabled > "$port/power/wakeup"
HOOK
sudo install -o root -g root -m 0755 "$hook" /usr/lib/systemd/system-sleep/t1g-rp05-wakeup
echo 'T1g-Suspend-Fix installiert. Er greift vor dem nächsten Standby.'
