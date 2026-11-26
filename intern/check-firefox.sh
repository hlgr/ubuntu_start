#!/usr/bin/env bash
set -euo pipefail
candidate=$(LC_ALL=C apt-cache policy firefox | awk '/Candidate:/ {print $2}')
apt-cache madison firefox | awk -F'|' -v v="$candidate" '{gsub(/ /,"",$2); if ($2==v && $3 ~ /https:\/\/packages[.]mozilla[.]org\/apt/) ok=1} END {exit !ok}' || { echo "Firefox-Kandidat stammt nicht aus dem Mozilla-Repository."; exit 1; }
