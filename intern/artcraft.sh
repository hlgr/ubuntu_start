#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
wget -qO "$tmp/artcraft.gpg" https://getartcraft.com/keys/artcraft.gpg
fingerprint=$(gpg --batch --show-keys --with-colons "$tmp/artcraft.gpg" |
    awk -F: '$1=="pub" {primary=1} primary && $1=="fpr" {print $10; primary=0}')
if [[ $fingerprint != 2B76741B414AAD6CD33E631213A005C0B9D7C3ED ]]; then
    echo 'Unerwarteter ArtCraft-Schlüssel. Bitte den Fingerabdruck beim Anbieter prüfen.' >&2
    exit 1
fi
wget -qO "$tmp/artcraft.sources" https://getartcraft.com/apt/artcraft.sources
grep -Eiq '^Signed-By:[[:space:]]+/etc/apt/keyrings/artcraft\.gpg[[:space:]]*$' "$tmp/artcraft.sources" || {
    echo 'Die ArtCraft-Paketquelle verweist nicht auf den erwarteten Schlüssel.' >&2
    exit 1
}
sudo install -d -m 0755 /etc/apt/keyrings
sudo install -m 0644 "$tmp/artcraft.gpg" /etc/apt/keyrings/artcraft.gpg
sudo install -m 0644 "$tmp/artcraft.sources" /etc/apt/sources.list.d/artcraft.sources
