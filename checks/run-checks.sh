#!/usr/bin/env bash
set -uo pipefail

CHECK_DIR=/usr/local/libexec/ny-checks
status=0

for check in "$CHECK_DIR"/*.sh; do
    [ -e "$check" ] || { echo "Перевірки не знайдено в $CHECK_DIR"; exit 1; }
    name=$(basename "$check" .sh)
    if bash "$check" >/dev/null 2>&1; then
        echo "$name: PASS"
    else
        echo "$name: FAIL"
        status=1
    fi
done

exit $status
