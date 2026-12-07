# shellcheck shell=bash
# PCI-Klassen 03xx sind Grafikcontroller. Auch im Hybridmodus anhand von sysfs prüfen.
has_nvidia() {
    local device
    for device in /sys/bus/pci/devices/*; do
        [[ -r $device/vendor && -r $device/class ]] || continue
        if [[ $(<"$device/vendor") == 0x10de && $(<"$device/class") == 0x03* ]]; then return 0; fi
    done
    return 1
}
has_wwan() {
    local device
    [[ -r /sys/class/dmi/id/sys_vendor && $(</sys/class/dmi/id/sys_vendor) == LENOVO* ]] || return 1
    for device in /sys/bus/pci/devices/*; do
        [[ -r $device/vendor && -r $device/device ]] || continue
        if [[ $(<"$device/vendor") == 0x17cb && $(<"$device/device") == 0x0308 ]]; then return 0; fi
    done
    return 1
}
