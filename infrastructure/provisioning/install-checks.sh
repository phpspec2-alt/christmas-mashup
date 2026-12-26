#!/usr/bin/env bash
set -euo pipefail

HOST_DIR="$1"
shift
BASE=/usr/local/libexec/ny-checks

install -d -m 700 -o root -g root "$BASE"
install -m 700 -o root -g root /home/vagrant/run-checks.sh "$BASE/run-checks.sh"
rm -f /home/vagrant/run-checks.sh

if [ "$#" -gt 0 ]; then
    install -d -m 700 -o root -g root "$BASE/$HOST_DIR"
    for check in "$@"; do
        install -m 700 -o root -g root "/home/vagrant/$check" "$BASE/$HOST_DIR/$check"
        rm -f "/home/vagrant/$check"
    done
fi
