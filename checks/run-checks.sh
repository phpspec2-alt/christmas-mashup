#!/usr/bin/env bash
set -uo pipefail

BASE_DIR=/usr/local/libexec/ny-checks
HOST_DIR="$BASE_DIR/$(hostname -s)"
status=0

shopt -s nullglob
checks=("$HOST_DIR"/*.sh)
shopt -u nullglob

if [ "${#checks[@]}" -eq 0 ]; then
    echo "Для цієї ВМ ($(hostname -s)) перевірок немає."
    exit 0
fi

for check in "${checks[@]}"; do
    name=$(basename "$check" .sh)
    if timeout 10 bash "$check"; then
        echo "$name: PASS"
    else
        echo "$name: FAIL"
        status=1
    fi
done

exit $status
