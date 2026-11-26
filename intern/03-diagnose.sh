#!/usr/bin/env bash
set -u
source "$(dirname -- "$0")/hardware.sh"
uname -r
lspci -nnk | grep -EA3 'VGA|3D controller|Display controller|Network controller'
mokutil --sb-state
echo 'OpenGL-Renderer der Sitzung'
glxinfo -B
if has_nvidia; then
    if ! nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv; then
        echo 'NVIDIA-Treiber nicht erreichbar. Nach dem Neustart erneut prüfen.'
    fi
    echo 'OpenGL-Renderer mit NVIDIA-Offload'
    __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia glxinfo -B
fi
vulkaninfo --summary
iw dev
while read -r iface; do iw dev "$iface" link; done < <(iw dev | awk '$1=="Interface"{print $2}')
vainfo
journalctl --no-pager -b -k --grep='(?i)nvidia|nouveau|NVRM|firmware' -n 60 || true
echo 'Qualcomm-PCI-Geräte mit Geräte- und Subsystemkennung'
lspci -nnv -d 17cb: | sed -n '/^[^[:space:]]/p; /Subsystem:/p'
if command -v mmcli >/dev/null; then mmcli -L; fi
if has_wwan; then
    rfkill list
    lsusb
    apt-cache policy lenovo-fccunlock lenovo-cfgservice
    journalctl --no-pager -b -u ModemManager -u lenovo-cfgservice -n 100
    journalctl --no-pager -b -1 -u ModemManager -n 80 || true
fi
