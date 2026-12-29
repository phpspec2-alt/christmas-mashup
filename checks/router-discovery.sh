#!/bin/bash

EXPECTED_FILE="/usr/local/libexec/ny-checks/router.expected"
iface=""

if [[ ! -s "$EXPECTED_FILE" ]]; then
    echo "FAIL"
    exit 1
fi
router=$(cat "$EXPECTED_FILE")

for path in /sys/class/net/*; do
    if [[ "$(cat "$path/address")" == "02:00:00:00:01:01" ]]; then
        iface="${path##*/}"
        break
    fi
done

if [[ -n "$iface" ]] &&
   ping -I "$iface" -c 1 -W 2 "$router" >/dev/null 2>&1; then
    echo "PASS"
    exit 0
fi

echo "FAIL"
exit 1
