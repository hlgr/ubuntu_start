# shellcheck shell=bash
firmware() {
    local rc=0
    fwupdmgr get-devices || return $?
    fwupdmgr refresh || { rc=$?; [[ $rc == 2 ]] || return "$rc"; }
    rc=0
    fwupdmgr get-updates || { rc=$?; [[ $rc == 2 ]] || return "$rc"; }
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
